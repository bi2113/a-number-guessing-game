# A number guessing game

**How many random tries does it take to hit your number?**

A tiny Windows app that guesses random numbers until it finds yours, and shows every single try.

## Features

v1.1.2
- Added a Reset button next to the speed slider to return to the default speed

v1.1.1 (or v1.1.0)
- Settings window (gear button) with dark mode and sound on/off
- Custom range: set your own maximum, or leave it empty for automatic
- Speed slider, from 2 guesses per second to instant
- App icon
- Your settings are saved between sessions

v1.0.1
- Added an app icon for the .exe and the window.

v1.0.0
- Automatic range: 115 searches 0-200, 254 searches 0-300, up to 1,000,000
- Live list of every try, with the winning guess highlighted
- No repeated guesses within a search
- Find, Stop and Clear buttons, plus Enter to search
- No third-party dependencies

## Build and run

Requires Windows with .NET Framework 4 (included in Windows 10 and 11).

1. Download or clone this repository.
2. Double-click `build.bat`.
3. Run `NumberFinder.exe`.

Prefer not to build? Double-click `number_finder.bat` (PowerShell version of the same app; a console window may appear beside it).

## Files

| File | Purpose |
|---|---|
| `NumberFinder.cs` | App source code (C#, WinForms) |
| `build.bat` | Builds the `.exe` |
| `number_finder.bat` | Script-only version |

## Preview Images:

# v1.1.2:

- Main UI:

<img width="723" height="481" alt="image" src="https://github.com/user-attachments/assets/228d43be-3a6e-4a4c-b451-a790792ef5c5" />

- Setting UI:

<img width="390" height="480" alt="image" src="https://github.com/user-attachments/assets/1f81e762-0cb0-4dbf-b6f1-f24cd7e3a374" />

## Contributing

Issues and pull requests are welcome.

## Credits

Made by me, powered by Claude (Anthropic).

## License

[MIT](LICENSE)
