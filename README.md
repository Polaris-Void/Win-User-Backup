<div align="center">

English | [فارسی](README.FA.md)

</div>

# Windows User Folders Backup & Restore Utility

A fast, lightweight, and automated pair of Windows batch scripts. **`User Backup.bat`** safely copies your essential user folders (Desktop, Downloads, Documents, Pictures, Music, and Videos) to `C:\User Backup` using the high-performance **Robocopy** engine, and **`User Restore.bat`** merges them back into your profile without overwriting or deleting anything.

Unlike naive backup scripts that rely solely on hardcoded paths, this tool dynamically queries the Windows Registry (`User Shell Folders`) to detect custom folder locations, redirected drives, and Microsoft OneDrive synchronizations.

---

## ✨ Features

### 📥 User Backup.bat

- **🔑 Automatic Elevation (UAC):** Relaunches itself as Administrator through PowerShell (`RunAs`) when needed. A guard flag prevents endless relaunch loops if elevation fails.
- **🧠 Dynamic Registry Resolution:** Reads `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders` to find the real folder paths. Value names containing spaces (`My Music`, `My Pictures`, `My Video`) are parsed correctly, and `%USERPROFILE%`-style variables are expanded.
- **☁️ Smart Fallback Chain:** Registry path → standard profile folder → OneDrive sync folders (`%OneDrive%`, `%OneDriveConsumer%`, `%OneDriveCommercial%`, `%USERPROFILE%\OneDrive`).
- **⚡ Robust Robocopy Engine:** Uses `/E /COPY:DAT /DCOPY:DAT` to preserve files, directory structures, attributes, and timestamps. Re-runs only copy new or changed files.
- **🛡️ Recursion & Junction Safety:** Excludes junction points (`/XJ`) and the backup folder itself (`/XD "C:\User Backup"`).
- **⏳ Low-Latency Retries:** `/R:1 /W:1` skips stubborn, locked files instead of freezing the backup.
- **🚫 Zero Log Files:** No `.log` file is ever created and all Robocopy output is silenced. Any existing `*.log` files in the top level of `C:\User Backup` are purged at launch (subfolders are never touched, so log files you backed up from your own folders stay safe).
- **🎨 Clean, Flicker-Free Console:** Cyan theme, boxed header, and one live status line per folder with dot padding.
- **⏱️ Non-Freezing Countdown:** A 10-second inline countdown (`10..1`) that ends instantly on any keypress and keeps running even in elevated or redirected consoles.

### 📤 User Restore.bat

- **✅ Confirmation Prompt:** Nothing happens until you press `Y`. Pressing `N` cancels.
- **🧩 Non-Destructive Merge:** Restores only files that are missing from your profile. Existing files are never overwritten and nothing is ever deleted (`/XC /XN /XO`, no `/MIR` or `/PURGE`).
- **🎯 Smart Destinations:** Uses the same registry → profile → OneDrive resolution, so files land in the folders Windows actually uses. If a folder does not exist yet, it is created.
- **⏭️ Graceful Skipping:** Folders that are not present in the backup are marked `SKIP`.
- **🔒 Backup Stays Untouched:** `C:\User Backup` is only read, never modified.
- **🎨 Same Look & Feel:** Identical header, status lines, and countdown as `User Backup.bat`.

---

## 🔒 Removing the Windows Security Warnings

When you download these scripts from the internet, Windows attaches a hidden **"Mark of the Web"** flag to them. Because batch files carry no digital signature, that flag makes Windows show security popups before a script can start:

- A white **"Open File — Security Warning"** dialog that says the publisher is *Unknown*.
- A blue **SmartScreen** window (*"Windows protected your PC"* or *"SmartScreen can't be reached right now"*) with **Run** / **Don't Run** buttons.

These popups do **not** mean anything is wrong with the scripts — they appear for every unsigned file downloaded from the internet. The flag is stored *next to the file itself* (in an NTFS data stream), so no line of code inside a `.bat` can remove it; it has to be cleared from the file. Once it is cleared, both popups disappear and the scripts open with a plain double-click.

### Option A — before extracting the package (best: zero popups ever)

Windows passes the flag from the downloaded **`.zip`** on to every file it extracts. Clear it from the ZIP first and no file inside will ever carry it:

1. Right-click the downloaded `.zip` → **Properties** → tick **Unblock** at the bottom → **OK**.
2. Extract the package **after** that. Done — the white and blue popups never appear, not even once.

(Inside PowerShell the same step is `Unblock-File .\Polaris-Void-Remediation-2026-12-20.zip`.)

### Option B — after extracting: run `Unblock-All.cmd` once

If the package is already extracted, use the small helper shipped next to the script folders, **`Unblock-All.cmd`**:

1. Double-click **`Unblock-All.cmd`**.
2. Wait for `[SUCCESS] All scripts in this package are now unblocked.`
3. Double-click any script — the white and blue popups are gone.

It removes the flag from **every** `.bat` / `.cmd` file in the whole package (all utilities, not just this one), takes about a second, and touches nothing else. Note that the helper file itself was downloaded too, so its **first** run may show the white popup one final time — click **Run** there; that is the very last popup you will see.

### Manual alternatives

- **Per file:** right-click the `.bat` → **Properties** → tick **Unblock** at the bottom → **OK**.
- **PowerShell:** `Get-ChildItem -Path '.' -Recurse -Include *.bat,*.cmd -File | Unblock-File`

### Good to know

- `Unblock-All.cmd` needs **PowerShell 3.0 or newer** (built into Windows 8.1/10/11). On older systems use the per-file **Properties → Unblock** method.
- The popups only ever come back for files you download **again**. The helper does **not** disable SmartScreen, UAC, or any Windows security feature — it only clears the flag on the files you already have.
- **Administrator consent (UAC)** is a separate Windows mechanism: these tools genuinely need admin rights, so Windows will still show its standard *"Do you want to allow this app to make changes?"* prompt when a script self-elevates. That prompt is normal — the same one every software installer shows.
- The scripts are plain text: open any of them in Notepad before running if you want to see exactly what they do.

---

## 📂 Backed-Up Folders

| Folder        | Backup Location            | Registry Value Name                      |
| ------------- | -------------------------- | ---------------------------------------- |
| **Desktop**   | `C:\User Backup\Desktop`   | `Desktop`                                |
| **Downloads** | `C:\User Backup\Downloads` | `{374DE290-123F-4565-9164-39C4925E467B}` |
| **Documents** | `C:\User Backup\Documents` | `Personal`                               |
| **Music**     | `C:\User Backup\Music`     | `My Music`                               |
| **Pictures**  | `C:\User Backup\Pictures`  | `My Pictures`                            |
| **Videos**    | `C:\User Backup\Videos`    | `My Video`                               |

---

## 🚀 How to Use

### Backup

1. Download `User Backup.bat` (and `User Restore.bat`) and save them anywhere, for example on your Desktop.
2. **Double-click** `User Backup.bat`.
3. Confirm the **UAC** prompt when asked for Administrator permissions.
4. Watch the live status of each folder. All data is copied to **`C:\User Backup`**.
5. The window closes after 10 seconds, or immediately when you press any key.

### Restore

1. If you are on a fresh Windows install or another PC, first copy your backup so that it is located at **`C:\User Backup`**.
2. **Double-click** `User Restore.bat` and confirm the **UAC** prompt.
3. Press **`Y`** to confirm the restore (or `N` to cancel).
4. Missing files are merged back into your profile folders. The window closes after 10 seconds, or on any keypress.

---

## 🖥️ Console Preview

```text
+============================================================+
|                    USER PROFILE BACKUP                     |
+============================================================+

Target Path  : C:\User Backup
User Profile : C:\Users\YourName

[+] Desktop ....................................... [  DONE  ]
[+] Downloads ..................................... [  DONE  ]
[+] Documents ..................................... [  DONE  ]
[+] Music ......................................... [  DONE  ]
[+] Pictures ...................................... [  DONE  ]
[+] Videos ........................................ [  SKIP  ]

Backup completed successfully.

Closing in  7 s ...  press any key to exit
```

| Status       | Meaning                                                                                 |
| ------------ | --------------------------------------------------------------------------------------- |
| `[  DONE  ]` | The folder was processed successfully.                                                  |
| `[  SKIP  ]` | The source folder (Backup) or the backed-up folder (Restore) was not found.             |
| `[ FAILED ]` | Robocopy reported an error (for example, files that stayed locked after the retry).     |

---

## ⚙️ Customization

- **Change the backup location:** Edit the `BackupRoot` line near the top of **both** scripts (`set "BackupRoot=C:\User Backup"`).
- **Let newer backup files replace older ones on restore:** In `User Restore.bat`, replace `/XC /XN /XO` with `/XO`. Existing files that are newer than the backup are still preserved.
- **Also purge logs recursively:** In `User Backup.bat`, add `/s` to the `del` command on the log-purge line. Note that this also deletes `.log` files that belong to your backed-up data.

---

## ⚠️ Notes & Limitations

- The backup lives on your system drive by default. To protect against disk failure, copy `C:\User Backup` to an external drive or cloud storage as well.
- Backups are additive: files that you delete from your profile later are **not** removed from `C:\User Backup`.
- If OneDrive Files On-Demand is enabled, online-only files may be downloaded while they are copied.
- Run the scripts from your own administrator account. If UAC elevates through a different account, `%USERPROFILE%` and the registry hive refer to that account instead.
- Only the six standard folders are covered. `AppData`, browser profiles, and installed programs are not included.

---

## 💻 System Requirements

- **OS:** Windows 7, Windows 8.1, Windows 10, or Windows 11.
- **PowerShell:** Required for automatic UAC elevation and the countdown timer.
- **Permissions:** Administrator access (requested automatically).
