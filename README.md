<div align="center">

English | [فارسی](README.FA.md)

# Win-User-Backup

**Back up and restore your Windows user folders with two double-clicks.**

Two batch scripts copy the six standard user folders — Desktop, Downloads, Documents, Music, Pictures and Videos — to `C:\User Backup`, and restore missing files from there later. Folder locations are resolved from the registry (`User Shell Folders`), so redirected and OneDrive folders are found where they actually live.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#safety)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#safety)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#features)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

</div>

---

## Features

- **Smart folder resolution** — registry first, then the standard profile path, then OneDrive sync folders
- **Non-destructive restore** — asks for confirmation (Y/N) and only copies files that are missing; existing files are never overwritten or deleted (`/XC /XN /XO`, no `/MIR` or `/PURGE`)
- **Backup overwrites its own copy** — newer files replace the previous backup in `C:\User Backup`; nothing in your profile is touched
- **Junctions skipped** (`/XJ`) so redirected folders cannot cause loops or double copies
- **No administrator rights** — these are your own folders; elevating through a different admin account would point `%USERPROFILE%` and the registry at that account instead
- Per-folder DONE / SKIP / FAILED status with a final count; if zero folders could be processed the result is reported as an error, never as success
- 10-second auto-close countdown (any key exits)

## Requirements

Windows 10/11 (built-in `robocopy` and PowerShell). No administrator rights are needed or requested — run it from your own account. If `C:\User Backup` was created by an older elevated version and your account cannot write into it, delete or rename that folder and re-run so it is recreated as yours.

## Usage

1. Download the repository (Code → Download ZIP) and extract it.
2. Run **`Win-User-Backup/User Backup.bat`**. Watch each folder report DONE, SKIP or FAILED, and the final done/skipped/failed count.
3. ⚠️ Your files land in `C:\User Backup\Desktop`, `...\Downloads`, etc. — **on the same disk as Windows (drive C:)**. Copy that folder to another drive for a real backup; the script prints this warning on every run.
4. To restore, run **`Win-User-Backup/User Restore.bat`**, confirm with `Y`, and missing files are copied back into your profile folders.

## What it changes

<table width="100%">
<thead><tr><th align="left">Action</th><th align="left">What changes</th><th align="left">Undo</th></tr></thead>
<tbody>
<tr><td align="left">Backup</td><td align="left">Creates/updates `C:\User Backup\<Folder>` copies; deletes nothing</td><td align="left">Delete `C:\User Backup`</td></tr>
<tr><td align="left">Restore</td><td align="left">Copies missing files from `C:\User Backup` into your profile folders; never overwrites or deletes existing files</td><td align="left">Delete the restored files manually</td></tr>
</tbody></table>


## Safety

- ⚠️ **The backup lives on `C:`, the same disk as Windows** — it does not protect against disk failure or a Windows reinstall that formats the drive. Copy `C:\User Backup` to another drive.
- ⚠️ Backup is **not versioned and not a mirror**: re-running it replaces the previous backup copy of changed files, but files you deleted from your profile are **not** deleted from the backup — stale copies stay there until you remove them. It is a growing copy, not a history and not an exact mirror.
- AppData, browser profiles, registry settings and files outside the six folders are **not** backed up.
- Locked files (open documents) may fail with a FAILED status; close apps and re-run.

## FAQ

**Does restore overwrite my current files?**
No. Restore only adds files that are missing; anything already present — newer or older — is left exactly as it is.

**Does it need administrator rights?**
No. It copies your own folders, so it runs as you. (Older versions elevated; that was unnecessary and could point the backup at a different admin account's profile.)

**A folder says SKIP — why?**
Its location could not be resolved (registry, profile and OneDrive were all checked) or, on restore, the backup subfolder does not exist.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md) for the security policy and disclaimer.
