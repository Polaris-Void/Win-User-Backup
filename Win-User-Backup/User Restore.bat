@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Capture environment paths while delayed expansion is still off,
:: so a "!" pair inside %TEMP%/%USERPROFILE%/OneDrive paths is not
:: re-scanned as a variable later; the saved copies are only ever
:: expanded with !...!, whose value is not re-scanned.
set "SavedTEMP=%TEMP%"
set "SavedUSERPROFILE=%USERPROFILE%"
set "SavedOneDrive=%OneDrive%"
set "SavedOneDriveConsumer=%OneDriveConsumer%"
set "SavedOneDriveCommercial=%OneDriveCommercial%"
set "BackupRoot=%SystemDrive%\User Backup"
:: Remember the console code page so it can be restored on exit
:: (matters when run from an existing console, not double-click).
for /f "tokens=2 delims=:" %%C in ('chcp') do set "OrigCP=%%C"
set "OrigCP=%OrigCP: =%"
setlocal EnableExtensions EnableDelayedExpansion
:: UTF-8 console, so non-ASCII folder paths read back from the
:: PowerShell registry helper below are not mangled by a legacy
:: OEM code page. (In a double-clicked window this closes with it.)
chcp 65001 >nul

:: ============================================================================
:: User Restore.bat
:: Merges "%SystemDrive%\User Backup" back into the current user's standard folders.
:: Non-destructive: nothing is deleted and existing files are never overwritten.
:: ============================================================================

:: No administrator rights are needed or requested: this restores into
:: the current user's own folders, and elevating through a different admin
:: account would make %USERPROFILE% and HKCU point at that account instead.

color 0B
title User Profile Restore

set "Errors=0"
set "DoneCount=0"
set "SkipCount=0"
set "FailCount=0"

cls
echo +============================================================+
echo ^|                    USER PROFILE RESTORE                    ^|
echo +============================================================+
echo.
echo Source Path  : !BackupRoot!
echo User Profile : !USERPROFILE!
echo.

if not exist "!BackupRoot!\" (
    echo ERROR: Backup folder not found.
    echo.
    call :Countdown
    color
    call :RestoreConsole
    exit /b 1
)

:: ---- Confirmation ---------------------------------------------------------
echo Missing files will be restored into your profile folders.
echo Existing files are never overwritten or deleted.
echo.
choice /c YN /n /m "Proceed with restore? [Y/N]: "
if !errorlevel! NEQ 1 (
    echo.
    echo Restore cancelled.
    echo.
    call :Countdown
    color
    call :RestoreConsole
    exit /b 2
)
echo.

:: Random restore-log name (not a fixed, predictable TEMP path).
set "LogFile=!SavedTEMP!\Win-User-Backup-restore-!RANDOM!!RANDOM!.log"
if exist "!LogFile!\" (
    echo ERROR: "!LogFile!" is a folder, not a log file.
    echo        Rename or delete that folder and re-run.
    echo.
    call :Countdown
    color
    call :RestoreConsole
    exit /b 1
)
del "!LogFile!" >nul 2>&1
echo Robocopy log: !LogFile!
echo.

:: ---- Folders: display name, "User Shell Folders" registry value name ------
call :RestoreFolder "Desktop"   "Desktop"
call :RestoreFolder "Downloads" "{374DE290-123F-4565-9164-39C4925E467B}"
call :RestoreFolder "Documents" "Personal"
call :RestoreFolder "Music"     "My Music"
call :RestoreFolder "Pictures"  "My Pictures"
call :RestoreFolder "Videos"    "My Video"

echo.
echo Folders: !DoneCount! done, !SkipCount! skipped, !FailCount! failed.
if "!DoneCount!"=="0" (
    echo ERROR: Nothing was restored - no backup folder could be processed.
    set "Errors=1"
) else if not "!Errors!"=="0" (
    echo Restore completed with errors.
) else if not "!SkipCount!"=="0" (
    echo Restore completed with warnings - !SkipCount! folder^(s^) were SKIPPED
    echo and were NOT restored. This is reported as an error exit code.
    set "Errors=1"
) else (
    echo Restore completed successfully.
)
echo.
call :Countdown
color
call :RestoreConsole
exit /b %Errors%


:: ============================================================================
:: :RestoreFolder  [display name] [registry value name]
:: Non-destructive merge: /XC /XN /XO skips every file that already exists in
:: the destination, and there is no /MIR or /PURGE, so nothing is deleted.
:: ============================================================================
:RestoreFolder
set "Name=%~1"
call :PrintPrefix
if not exist "!BackupRoot!\!Name!\" (
    set /a SkipCount+=1
    call :PrintStatus "  SKIP  "
    goto :eof
)
call :ResolveFolder "%~2"
if "!ResolveFailed!"=="1" (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
    echo         Registry location could not be read; no fallback folder was used.
    goto :eof
)
if not defined Resolved (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
    goto :eof
)
if /i "!Resolved!"=="!BackupRoot!" (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
    echo         Recorded folder is the backup folder itself; refusing.
    goto :eof
)
powershell -NoProfile -Command "try { if ($env:Resolved.StartsWith($env:BackupRoot + '\', [StringComparison]::OrdinalIgnoreCase)) { exit 0 } else { exit 1 } } catch { exit 2 }" >nul 2>&1
if errorlevel 2 (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
    echo         Could not verify the recorded folder is outside the backup; refusing.
    goto :eof
)
if not errorlevel 1 (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
    echo         Recorded folder is inside the backup folder itself; refusing.
    goto :eof
)
if "!Resolved:~3!"=="" (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
    echo         Recorded folder is a drive root ^(!Resolved!^); refusing.
    goto :eof
)
robocopy "!BackupRoot!\!Name!" "!Resolved!" /E /COPY:DAT /DCOPY:DAT /XJ /XC /XN /XO /R:1 /W:1 /NP /NDL /NFL /NJH /NJS /LOG+:"!LogFile!" >nul 2>&1
if errorlevel 8 (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
) else (
    set /a DoneCount+=1
    call :PrintStatus "  DONE  "
)
goto :eof


:: ============================================================================
:: :ResolveFolder  [registry value name]
:: Sets "Resolved" to the folder, or leaves it undefined if none exists.
:: The registry ("User Shell Folders") location is AUTHORITATIVE when a
:: value exists: if that folder is currently missing (for example its
:: drive is disconnected), files are restored to that recorded
:: folder (Robocopy recreates it) instead of silently going into a
:: different standard/OneDrive folder. The standard profile path and OneDrive folders are only used
:: when there is no registry value at all.
:: The registry value is read by PowerShell directly (not parsed from
:: "reg query" console output) and returned through a UTF-8 temporary
:: file, so paths with non-ASCII characters, spaces, quotes or special
:: batch characters (^ & ! %) survive intact. This script runs with
:: code page 65001 (UTF-8) so "set /p" reads that file correctly.
:: ============================================================================
:ResolveFolder
set "Resolved="
set "RegData="
set "ResolveFailed=0"
set "RegValueName=%~1"
set "XRD_FILE=!SavedTEMP!\~xrd_!RANDOM!!RANDOM!.tmp"
:: Exit codes: 0 = value read, 2 = no registry value (fallback is
:: allowed), 1 = the read itself failed (PowerShell blocked or
:: missing, access error, temp file unwritable). A failed read
:: must NEVER fall back to a different folder: the recorded path
:: is authoritative, so the folder is reported FAILED instead.
powershell -NoProfile -Command "try { $k=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'); if ($null -eq $k) { exit 2 }; $v=$k.GetValue($env:RegValueName,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames); if ($null -eq $v) { exit 2 }; $s=[Environment]::ExpandEnvironmentVariables([string]$v).Trim(); if ([string]::IsNullOrWhiteSpace($s)) { exit 2 }; [IO.File]::WriteAllText($env:XRD_FILE,$s+[Environment]::NewLine,(New-Object Text.UTF8Encoding($false))) } catch { exit 1 }" >nul 2>&1
set "RegExit=!errorlevel!"
if "!RegExit!"=="2" goto :ResolveNoRegistry
if not "!RegExit!"=="0" goto :ResolveError
set /p "RegData="<"!XRD_FILE!"
del "!XRD_FILE!" >nul 2>&1
if defined RegData (
    set "Resolved=!RegData!"
    goto :ResolveDone
)
goto :ResolveError

:ResolveError
del "!XRD_FILE!" >nul 2>&1
set "Resolved="
set "ResolveFailed=1"
goto :eof

:ResolveNoRegistry
del "!XRD_FILE!" >nul 2>&1
:: No registry value: standard profile folder, then OneDrive folders.
if exist "!SavedUSERPROFILE!\!Name!\" set "Resolved=!SavedUSERPROFILE!\!Name!"
if defined Resolved goto :ResolveDone
for %%R in ("!SavedOneDrive!" "!SavedOneDriveConsumer!" "!SavedOneDriveCommercial!" "!SavedUSERPROFILE!\OneDrive") do (
    if not defined Resolved if not "%%~R"=="" if exist "%%~R\!Name!\" set "Resolved=%%~R\!Name!"
)

if defined Resolved goto :ResolveDone
set "Resolved=!SavedUSERPROFILE!\!Name!"

:ResolveDone
if defined Resolved if not "!Resolved:~3!"=="" if "!Resolved:~-1!"=="\" set "Resolved=!Resolved:~0,-1!"
goto :eof


:: ============================================================================
:: UI helpers
:: ============================================================================
:PrintPrefix
:: Prints "[+] Name ........" padded to a fixed width, without a line break.
set "Line=[+] !Name! ............................................................"
set "Line=!Line:~0,51!"
<nul set /p "=!Line! "
goto :eof

:PrintStatus
echo [%~1]
goto :eof


:: ============================================================================
:: :RestoreConsole - put the original console code page back.
:: (The colour is reset to the console default by "color" and the
:: window title stays; neither original value can be read back.)
:: ============================================================================
:RestoreConsole
if defined OrigCP chcp !OrigCP! >nul 2>&1
goto :eof


:: ============================================================================
:: :Countdown  - inline 10..1 timer, any key exits immediately.
:: If console input is redirected, [Console]::KeyAvailable throws; key detection
:: is then switched off and the timer simply runs out, so it never freezes.
:: ============================================================================
:Countdown
set "CdCmd=$cr = [string][char]13; $canKey = $true;"
set "CdCmd=!CdCmd! try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch { $canKey = $false };"
set "CdCmd=!CdCmd! for ($i = 10; $i -ge 1; $i--) {"
set "CdCmd=!CdCmd! [Console]::Write($cr + 'Closing in ' + $i.ToString().PadLeft(2) + ' s ...  press any key to exit  ');"
set "CdCmd=!CdCmd! $end = (Get-Date).AddSeconds(1);"
set "CdCmd=!CdCmd! while ((Get-Date) -lt $end) {"
set "CdCmd=!CdCmd! if ($canKey) { try { if ([Console]::KeyAvailable) { [void][Console]::ReadKey($true); [Console]::WriteLine(); exit } } catch { $canKey = $false } };"
set "CdCmd=!CdCmd! Start-Sleep -Milliseconds 50 } };"
set "CdCmd=!CdCmd! [Console]::WriteLine()"
powershell -NoProfile -Command "!CdCmd!"
goto :eof
