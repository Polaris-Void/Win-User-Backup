<div align="center">

English | [فارسی](README.FA.md)

# Win-User-Backup

**Back up and restore your Windows user folders with two double-clicks.**

Two batch scripts copy the six standard user folders — Desktop, Downloads, Documents, Music, Pictures and Videos — to `%SystemDrive%\User Backup`, and restore missing files from there later. Folder locations are resolved from the registry (`User Shell Folders`), so redirected and OneDrive folders are found where they actually live.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#safety)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#safety)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#features)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

</div>

---

**Download (V6):** [release page](https://github.com/Polaris-Void/Win-User-Backup/releases/tag/V6) · [User.Backup.bat](https://github.com/Polaris-Void/Win-User-Backup/releases/download/V6/User.Backup.bat) · [User.Restore.bat](https://github.com/Polaris-Void/Win-User-Backup/releases/download/V6/User.Restore.bat) · [Win-User-Backup.zip](https://github.com/Polaris-Void/Win-User-Backup/releases/download/V6/Win-User-Backup.zip)

## Features

- **Smart folder resolution** — the registry (`User Shell Folders`) location is authoritative when recorded: if that folder is missing, Backup reports SKIP (and Restore recreates the recorded folder) instead of silently using a different folder. Only with no registry value does it fall back to the standard profile path, then OneDrive sync folders. If reading the registry itself fails (for example PowerShell is blocked), the folder is reported FAILED and no fallback folder is used
- **Confirmation first** — Backup and Restore both ask for confirmation (Y/N) before anything is created, deleted or overwritten; cancelling Backup changes nothing and exits with code `2`
- **Non-destructive restore** — only copies files that are missing; existing files are never overwritten or deleted (`/XC /XN /XO`, no `/MIR` or `/PURGE`)
- **Backup overwrites its own copy** — files Robocopy sees as changed (by size/timestamp) replace the previous backup in `%SystemDrive%\User Backup`; an older source file can overwrite a newer backup copy, and a change with identical size and timestamp may be missed. Nothing in your profile is touched
- **A recorded folder inside the backup itself is refused** — if a shell folder points into `%SystemDrive%\User Backup` (or the check itself cannot run), that folder is reported FAILED instead of a no-op DONE
- **Junctions skipped** (`/XJ`) so redirected folders cannot cause loops or double copies — but files reachable only through a junction are therefore not backed up
- **No administrator rights** — these are your own folders; elevating through a different admin account would point `%USERPROFILE%` and the registry at that account instead
- Per-folder DONE / SKIP / FAILED status with a final count and a Robocopy log (`backup.log` in the backup folder; restore log with a random name in `%TEMP%`; if the log path is a folder, the script stops with a clear error instead of waiting on a delete prompt) — DONE means Robocopy reported no serious error, not that every single file was copied; if zero folders could be processed, or any folder is SKIPPED or FAILED, the final message says so and the exit code is `1`, never a plain success with code `0` (exit codes: `0` all done, `1` error/incomplete, `2` cancelled)
- 10-second auto-close countdown (any key exits)

## Requirements

Windows 10/11 (built-in `robocopy` and PowerShell). No administrator rights are needed or requested — run it from your own account. If `%SystemDrive%\User Backup` was created by an older elevated version and your account cannot write into it, delete or rename that folder and re-run so it is recreated as yours.

## Usage

1. Download the V6 assets from the direct links at the top of this page (`User.Backup.bat` / `User.Restore.bat`, or the `Win-User-Backup.zip` containing both in a same-named folder) and extract the ZIP if you took it.
2. Run **`User Backup.bat`**, read the warning and confirm with `Y`. Watch each folder report DONE, SKIP or FAILED, and the final done/skipped/failed count.
3. ⚠️ Your files land in `%SystemDrive%\User Backup\Desktop`, `...\Downloads`, etc. — **on the same disk as Windows (the system drive, usually C:)**. Copy that folder to another drive for a real backup; the script prints this warning on every run.
4. To restore, run **`Win-User-Backup/User Restore.bat`**, confirm with `Y`, and missing files are copied back into your profile folders.

## What it changes

<table width="100%">
<thead><tr><th align="left">Action</th><th align="left">What changes</th><th align="left">Undo</th></tr></thead>
<tbody>
<tr><td align="left">Backup</td><td align="left">Creates/updates `%SystemDrive%\User Backup\<Folder>` copies after confirmation; changed files overwrite the previous backup copy and the previous <code>backup.log</code> is deleted and rewritten — nothing else is deleted, and nothing in your profile is touched</td><td align="left">Delete `%SystemDrive%\User Backup`</td></tr>
<tr><td align="left">Restore</td><td align="left">Copies missing files from `%SystemDrive%\User Backup` into your profile folders; never overwrites or deletes existing files</td><td align="left">Delete the restored files manually</td></tr>
</tbody></table>


## Safety

- ⚠️ **The backup lives on the system drive (`%SystemDrive%`, usually `C:`), the same disk as Windows** — it does not protect against disk failure or a Windows reinstall that formats the drive. Copy `%SystemDrive%\User Backup` to another drive.
- ⚠️ Backup is **not versioned and not a mirror**: re-running it replaces the previous backup copy of files Robocopy sees as changed (size/timestamp), but files you deleted from your profile are **not** deleted from the backup — stale copies stay there until you remove them. It is a growing copy, not a history and not an exact mirror.
- AppData, browser profiles, registry settings and files outside the six folders are **not** backed up.
- Locked files (open documents) may fail with a FAILED status; close apps and re-run.
- File data, timestamps and attributes are copied (`/COPY:DAT`); ACLs and ownership are not preserved.
- OneDrive cloud-only (placeholder) files may be downloaded during backup, or fail; make them available offline first if that matters.
- Run from an existing console, the scripts restore the original console code page on exit, but the colour is reset to the console default and the window title stays changed. If `%SystemDrive%\User Backup` is a junction/symlink, the backup is written to its target — only do that with a target you trust.
- If an older backup sits at `C:\User Backup` but Windows is not on `C:`, move it to `%SystemDrive%\User Backup` first — that is where these scripts look now.

## FAQ

**Does restore overwrite my current files?**
No. Restore only adds files that are missing; anything already present — newer or older — is left exactly as it is.

**Does it need administrator rights?**
No. It copies your own folders, so it runs as you. (Older versions elevated; that was unnecessary and could point the backup at a different admin account's profile.)

**A folder says SKIP — why?**
Its recorded registry location does not exist (for example a disconnected drive — the script will not silently substitute another folder), no location could be resolved at all, or, on restore, the backup subfolder does not exist. A run with any SKIP ends with a warning message and exit code `1`, because part of the backup/restore did not happen.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md) for the security policy and disclaimer.
