@echo off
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

set "BackupRoot=%SystemDrive%\User Backup"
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
    exit /b 2
)
echo.

set "LogFile=%TEMP%\Win-User-Backup-restore.log"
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
) else if "!Errors!"=="0" (
    echo Restore completed successfully.
) else (
    echo Restore completed with errors.
)
echo.
call :Countdown
color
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
if not defined Resolved (
    set "Errors=1"
    set /a FailCount+=1
    call :PrintStatus " FAILED "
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
set "RegValueName=%~1"
set "XRD_FILE=%TEMP%\~xrd_%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "try { $k=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'); if ($null -eq $k) { exit 1 }; $v=$k.GetValue($env:RegValueName,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames); if ($null -eq $v) { exit 1 }; $s=[Environment]::ExpandEnvironmentVariables([string]$v); if ([string]::IsNullOrWhiteSpace($s)) { exit 1 }; [IO.File]::WriteAllText($env:XRD_FILE,$s+[Environment]::NewLine,(New-Object Text.UTF8Encoding($false))) } catch { exit 1 }" >nul 2>&1
if errorlevel 1 goto :ResolveNoRegistry
set /p "RegData="<"!XRD_FILE!"
del "!XRD_FILE!" >nul 2>&1
if defined RegData (
    set "Resolved=!RegData!"
    goto :ResolveDone
)

:ResolveNoRegistry
del "!XRD_FILE!" >nul 2>&1
:: No registry value: standard profile folder, then OneDrive folders.
if exist "!USERPROFILE!\!Name!\" set "Resolved=!USERPROFILE!\!Name!"
if defined Resolved goto :ResolveDone
for %%R in ("%OneDrive%" "%OneDriveConsumer%" "%OneDriveCommercial%" "%USERPROFILE%\OneDrive") do (
    if not defined Resolved if not "%%~R"=="" if exist "%%~R\!Name!\" set "Resolved=%%~R\!Name!"
)

if defined Resolved goto :ResolveDone
set "Resolved=!USERPROFILE!\!Name!"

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
