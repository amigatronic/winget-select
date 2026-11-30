# winget-select

Interactive, selective upgrades for [winget](https://learn.microsoft.com/windows/package-manager/winget/) on Windows.
List every upgradable program, tick only the ones you want, and install them silently with a single click.

![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)
![Platform: Windows 10/11](https://img.shields.io/badge/platform-Windows%2010%2F11-blue.svg)
![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE.svg)

> The images in this repository are **illustrative mockups** that show how the tool works.
> Replace them with real screenshots in `docs/images/` if you prefer.

## Features

- Checkbox window listing all packages reported by `winget upgrade`
- **Select all** / **Select none** buttons
- Window automatically sized to fit its content (capped to the screen size)
- Language-independent: columns are detected from the table layout, not from header names
- Silent upgrades with no confirmation prompts (`--silent --disable-interactivity`, licenses and sources accepted automatically)
- Single UAC prompt: the script relaunches itself as administrator once
- Includes packages with an unknown installed version (`--include-unknown`)
- No dependencies: only built-in Windows components (PowerShell, WinForms) and winget

## How it works

![Workflow](docs/images/workflow.png)

1. Launch `winget-select.bat` (or the `.ps1` directly).
2. The script asks for administrator rights once (UAC).
3. It runs `winget upgrade` and parses the table by column position.
4. A window with checkboxes lets you pick the packages to upgrade.
5. Each selected package is upgraded silently, one after another.

![Selection window](docs/images/gui-window.png)

![Console output](docs/images/console-output.png)

## Requirements

| Component | Requirement |
|-----------|-------------|
| OS | Windows 10 (1809+) or Windows 11 |
| winget | App Installer installed (`winget --version` must work) |
| PowerShell | Windows PowerShell 5.1 (built-in) or PowerShell 7+ |
| Rights | Administrator (requested automatically) |

## Quick start

1. Download or clone this repository:
   ```powershell
   git clone https://github.com/<your-user>/winget-select.git
   cd winget-select
   ```
2. Double-click **`winget-select.bat`**.
3. Accept the UAC prompt, tick the packages you want, click **Upgrade selected**.

> Double-clicking a `.ps1` file opens it in Notepad by default on Windows. That is why a `.bat` launcher is provided.

Detailed instructions are in [INSTALL.md](INSTALL.md).

## Usage

| Action | How |
|--------|-----|
| Select one package | Click its checkbox |
| Select everything | **Select all** |
| Clear the selection | **Select none** |
| Start the upgrade | **Upgrade selected** (or press Enter) |
| Cancel | Close the window |

Run from a terminal instead of the launcher:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\winget-select.ps1
```

## Excluding a package permanently

Use a winget pin so the package is never offered for upgrade:

```powershell
winget pin add --id Vendor.Package
winget pin list
winget pin remove --id Vendor.Package
```

## Troubleshooting

| Problem | Cause / Fix |
|---------|-------------|
| `winget` is not recognized | Install or update **App Installer** from the Microsoft Store |
| Script is blocked | Run it through `winget-select.bat`, or use `-ExecutionPolicy Bypass` as shown above |
| `Unexpected header: ...` | The winget output format changed; open an issue and paste the printed header line |
| `No upgradable packages found.` | Everything is up to date, or winget sources are unreachable (`winget source update`) |
| An installer still shows its own window | Some installers ignore `--silent`; this is a limitation of the package, not of the script |
| Package names look truncated | winget truncates long names; the `Id` column is always complete and is what gets upgraded |

## Project layout

```
winget-select/
|-- winget-select.ps1      Main script
|-- winget-select.bat      Double-click launcher
|-- README.md              This file
|-- INSTALL.md             Installation guide
|-- CONTRIBUTING.md        Contribution guidelines
|-- CHANGELOG.md           Version history
|-- LICENSE                MIT license
`-- docs/
    |-- winget-select-guide.pdf   Illustrated PDF guide
    `-- images/                   Images used by the documentation
```

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Released under the [MIT License](LICENSE).
