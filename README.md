# Tuck

Tuck your files away.

A Mac app that organizes folders such as Downloads, Desktop and Screenshots using simple rules. "Tuck" is a working name.

## Status

Step 1 of 12 done: project scaffold, design tokens and the main window with sample data. The app does not read or change any files yet, and the New rule and Create rule buttons do nothing.

## Requirements

- macOS 14 or later (so far only built on macOS 27.3)
- Xcode 27.3

## Build and run

Open `Tuck.xcodeproj` in Xcode, choose the Tuck scheme and press Command-R.

From Terminal:

```sh
xcodebuild -project Tuck.xcodeproj -scheme Tuck -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Debug/Tuck.app
```

## Layout

| Path | Contents |
|---|---|
| `Config/` | Display name and bundle identifier |
| `Tuck/App/` | App entry point and window state |
| `Tuck/DesignSystem/` | Spacing, radius, color, type and motion tokens |
| `Tuck/Resources/` | Asset catalog and String Catalog (English, French, Arabic) |
| `Tuck/SampleData/` | Placeholder folders and rules |
| `Tuck/Screens/` | Main window and inspector |
| `Tuck/Previews/` | Preview gallery |

## Previewing the design

Open `Tuck/Previews/PreviewGallery.swift` in Xcode and show the canvas (Option-Command-Return). It has light, dark, Arabic, French and empty-folder previews.

To run the built app in Arabic, right to left:

```sh
open -n build/Build/Products/Debug/Tuck.app --args -AppleLanguages "(ar)" -AppleTextDirection YES -NSForceRightToLeftWritingDirection YES
```

The French and Arabic strings need review by a native speaker before release.

## Renaming

Change `APP_DISPLAY_NAME` in `Config/App.xcconfig`. Replace the placeholder bundle identifier in the same file before shipping.

## Principles

- Never permanently delete a file.
- Local by default: no account, no server, no analytics.
- No third-party dependencies.
