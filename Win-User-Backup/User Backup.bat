@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: UTF-8 console, so non-ASCII folder paths read back from the
:: PowerShell registry helper below are not mangled by a legacy
:: OEM code page. (In a double-clicked window this closes with it.)
chcp 65001 >nul

:: ============================================================================
:: User Backup.bat
:: Copies the current user's standard folders to "%SystemDrive%\User Backup".
:: ============================================================================

:: No administrator rights are needed or requested: this copies the
:: current user's own folders, and elevating through a different admin
:: account would make %USERPROFILE% and HKCU point at that account instead.

color 0B
title User Profile Backup

set "BackupRoot=%SystemDrive%\User Backup"
set "Errors=0"
set "DoneCount=0"
set "SkipCount=0"
set "FailCount=0"

cls
echo +============================================================+
echo ^|                    USER PROFILE BACKUP                     ^|
echo +============================================================+
echo.
echo Target Path  : !BackupRoot!
echo User Profile : !USERPROFILE!
echo.
echo WARNING: "!BackupRoot!" is on the same disk as Windows ^(%SystemDrive%^).
echo          It does NOT protect against disk failure or a reinstall that
echo          formats the drive. Copy it to another drive afterwards.
echo.

:: ---- Make sure the target exists -------------------------------------------
if not exist "!BackupRoot!\" mkdir "!BackupRoot!" >nul 2>&1
if not exist "!BackupRoot!\" (
    echo ERROR: Cannot create the target folder "!BackupRoot!".
    echo        If an older elevated version created it and it is not
    echo        writable by your account, delete or rename it and re-run.
    echo.
    call :Countdown
    color
    exit /b 1
)

set "LogFile=!BackupRoot!\backup.log"
del "!LogFile!" >nul 2>&1
echo Robocopy log: !LogFile!
echo.

:: ---- Folders: display name, "User Shell Folders" registry value name ------
call :BackupFolder "Desktop"   "Desktop"
call :BackupFolder "Downloads" "{374DE290-123F-4565-9164-39C4925E467B}"
call :BackupFolder "Documents" "Personal"
call :BackupFolder "Music"     "My Music"
call :BackupFolder "Pictures"  "My Pictures"
call :BackupFolder "Videos"    "My Video"

echo.
echo Folders: !DoneCount! done, !SkipCount! skipped, !FailCount! failed.
if "!DoneCount!"=="0" (
    echo ERROR: Nothing was backed up - no folder could be processed.
    set "Errors=1"
) else if "!Errors!"=="0" (
    echo Backup completed successfully.
) else (
    echo Backup completed with errors.
)
echo.
call :Countdown
color
exit /b %Errors%


:: ============================================================================
:: :BackupFolder  [display name] [registry value name]
:: ============================================================================
:BackupFolder
set "Name=%~1"
call :PrintPrefix
call :ResolveFolder "%~2"
if not defined Resolved (
    set /a SkipCount+=1
    call :PrintStatus "  SKIP  "
    goto :eof
)
if not exist "!Resolved!\" (
    set /a SkipCount+=1
    call :PrintStatus "  SKIP  "
    echo         Recorded folder not found: !Resolved!
    goto :eof
)
robocopy "!Resolved!" "!BackupRoot!\!Name!" /E /COPY:DAT /DCOPY:DAT /XJ /XD "!BackupRoot!" /R:1 /W:1 /NP /NDL /NFL /NJH /NJS /LOG+:"!LogFile!" >nul 2>&1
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
:: drive is disconnected), the folder is reported SKIP instead of
:: silently backing up a different standard/OneDrive folder under its
:: name. The standard profile path and OneDrive folders are only used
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
