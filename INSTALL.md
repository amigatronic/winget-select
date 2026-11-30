# Installation

## 1. Check the prerequisites

Open **Windows PowerShell** and run:

```powershell
winget --version
$PSVersionTable.PSVersion
```

- `winget` must print a version number. If not, install **App Installer** from the Microsoft Store.
- PowerShell 5.1 or newer is required (Windows 10/11 ships with 5.1).

## 2. Get the files

Choose one method.

**Option A - Git**

```powershell
git clone https://github.com/<your-user>/winget-select.git
cd winget-select
```

**Option B - ZIP download**

1. On the repository page click **Code > Download ZIP**.
2. Extract the archive to a folder of your choice, for example `C:\Tools\winget-select`.
3. Keep `winget-select.ps1` and `winget-select.bat` in the **same folder**.

## 3. Unblock the files (only if downloaded as ZIP)

Windows may mark downloaded files as untrusted. Remove the mark:

```powershell
Get-ChildItem C:\Tools\winget-select -Recurse | Unblock-File
```

## 4. Run

Double-click **`winget-select.bat`**, accept the UAC prompt, then pick the packages to upgrade.

Alternative, from a terminal:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Tools\winget-select\winget-select.ps1
```

## 5. Optional: desktop shortcut

1. Right-click `winget-select.bat` > **Send to** > **Desktop (create shortcut)**.
2. Optional: right-click the shortcut > **Properties** > **Run: Minimized** to hide the launcher console window.

## Uninstall

Delete the folder. The script writes nothing to the registry and creates no files.
