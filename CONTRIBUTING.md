# Contributing

Thanks for your interest in improving winget-select.

## Reporting a bug

Open an issue and include:

- Windows version (`winver`) and display language
- winget version (`winget --version`)
- PowerShell version (`$PSVersionTable.PSVersion`)
- The exact error message and, if the table is not recognized, the header line printed by the script

## Suggesting a feature

Open an issue describing the use case before writing code.

## Pull requests

1. Fork the repository and create a branch (`feature/short-description`).
2. Keep the project dependency-free: only built-in Windows components and free tools.
3. Test on Windows PowerShell 5.1 and, if possible, on PowerShell 7.
4. Test with at least one non-English Windows language if you touch the parsing code.
5. Update `README.md` and `CHANGELOG.md` when behavior changes.
6. Open the pull request and fill in the template.

## Code style

- All code, comments, log messages and documentation must be written in **English**.
- Use clear variable names and keep functions small.
- Keep script files ASCII-only to avoid encoding problems in Windows PowerShell 5.1.
- Use CRLF line endings for `.ps1` and `.bat` files (enforced by `.gitattributes`).

## Testing checklist

- [ ] The window opens and lists the expected packages
- [ ] Select all / Select none work
- [ ] Selected packages are upgraded silently
- [ ] Closing the window upgrades nothing
- [ ] "No upgradable packages" case is handled
