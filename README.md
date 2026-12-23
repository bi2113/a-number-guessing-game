# A number guessing game

**How many random tries does it take to hit your number?**

A tiny Windows app that guesses random numbers until it finds yours, and shows every single try.

## Current Support

- iOS (iOS 16 or newer)
- Windows (10-11)

## Features

v1.2.0
- Support iOS and Windows
- New iPhone and iPad version (iOS 16 or newer), built with SwiftUI
- New look for Windows, matching the iPhone version: rounded buttons and a segmented Appearance picker (System, Light or Dark)
- Every try is kept in the list, even for huge ranges, with no trimming
- Faster: big ranges are prepared in the background, and the list only draws the rows on screen
- Dark mode on iPhone now follows your phone by default

iOS(experimental)
- Experimental iPhone and iPad version (iOS 16 or newer), built with SwiftUI

v1.1.2
- Added a Reset button next to the speed slider to return to the default speed

v1.1.1 (or v1.1.0)
- Settings window (gear button) with dark mode and sound on/off
- Custom range: set your own maximum, or leave it empty for automatic
- Speed slider, from 2 guesses per second to instant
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

## iPhone / iPad (experimental)

> Experimental: the iOS version may be unstable and has only been tested on one iPhone.

It isn't on the App Store, so you install it yourself (iOS 16 or newer):

1. Download `NumberGuessingGame.ipa` from [Releases](https://github.com/bi2113/a-number-guessing-game/releases).
2. Install it with a sideloading tool such as [Sideloadly](https://sideloadly.io) or [AltStore](https://altstore.io), using your Apple ID.
3. You may need to turn on **Developer Mode** in your iPhone's settings.

Notes:
- A free Apple ID gives you apps that expire after **7 days**, and you re-sign them to keep using them.
- Apple sign-in errors from sideloading tools are common and usually not the app's fault. Updating the tool and trying again can help.
- You can also build the `.ipa` yourself: open the **Actions** tab, choose **Build iOS app** and click **Run workflow**.

## Files

| File | Purpose |
|---|---|
| `NumberFinder.cs` | Windows app source code (C#, WinForms) |
| `build.bat` | Builds the `.exe` |
| `number_finder.bat` | Script-only Windows version |
| `icon.ico` | App icon |
| `ios/`, `project.yml` | iPhone and iPad source code (SwiftUI) |
| `.github/workflows/ios.yml` | Cloud build for the iOS app |

## Preview Images:

v1.2.0:

**iOS**

| Main UI | Setting UI |
|---|---|
| <img width="250" alt="iOS Main UI" src="https://github.com/user-attachments/assets/2c0332ca-04ad-4657-9fbf-024eb84a064c" /> | <img width="250" alt="iOS Setting UI" src="https://github.com/user-attachments/assets/e657b0d1-e737-4c9a-af6a-865de75826e9" /> |

**Windows**

| Main UI | Setting UI |
|---|---|
| <img width="280" alt="Windows Main UI" src="https://github.com/user-attachments/assets/f5db3d5f-e8ee-4d26-bfac-8fdc0d609d3e" /> | <img width="280" alt="Windows Setting UI" src="https://github.com/user-attachments/assets/2bf49187-7a9d-42e9-9775-2c2622610d73" /> |

iOS(experimental)

- Main UI:

<img width="250" alt="Main UI" src="https://github.com/user-attachments/assets/974d5057-c810-4815-9a9f-1cfa5537ddb8" />

- Setting UI:

<img width="250" alt="Settings UI" src="https://github.com/user-attachments/assets/37fefc73-be91-4810-bc04-d054627a861f" />

v1.1.2:

- Main UI:

<img width="450" alt="Main UI" src="https://github.com/user-attachments/assets/228d43be-3a6e-4a4c-b451-a790792ef5c5" />

- Setting UI:

<img width="250" alt="Settings UI" src="https://github.com/user-attachments/assets/1f81e762-0cb0-4dbf-b6f1-f24cd7e3a374" />

## Contributing

Issues and pull requests are welcome.

## Credits

Made by me, powered by Claude (Anthropic).

## License

[MIT](LICENSE)
