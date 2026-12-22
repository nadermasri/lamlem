# Tuck

<img src="Design/logo.png" width="128" alt="Tuck logo">

Tuck your files away.

A Mac app that organizes folders such as Downloads, Desktop and Screenshots using simple rules. "Tuck" is a working name.

## Status

Steps 1 to 3 of 12 done: the main window with sample data, the rule engine with on-device PDF understanding, and folder watching. The engine is not connected to the app yet. It reads and plans, and never changes a file.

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
| `Packages/TuckCore/` | Rule engine (`TuckCore`) and on-device AI (`TuckIntelligence`) |
| `Tools/`, `Design/` | Icon source script and logo |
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

## Tests

```sh
cd Packages/TuckCore && swift test
```

Tests only use temporary folders. The tests that call Apple's model are skipped on Macs without Apple Intelligence.

## Understanding PDFs

A rule can ask what a PDF is (invoice, receipt, bank statement, contract, resume, lecture slides, assignment, research paper) instead of guessing from its name.

- Text comes from the PDF itself, or from on-device text recognition for scanned pages (first 3 pages).
- Apple's Foundation Models framework classifies it. Nothing is sent off the Mac.
- It needs macOS 26 or later with Apple Intelligence turned on. Without it, the file is left alone and the reason is reported.
- The model can be wrong. A vendor or date is only used if it appears in the document.
- Arabic is not one of the model's listed languages. A short Arabic invoice was recognized in testing, which does not show it is reliable.

## How rules are applied

- The first enabled rule that matches a file wins.
- If a rule cannot decide (unreadable PDF, AI unavailable, missing vendor), the file is left alone and no later rule takes it.
- A rule with no conditions matches nothing.
- Existing files are never replaced: a number is added to the new name.
- Folders, links and hidden files are ignored.

## Watching folders

To try it on a new temporary folder:

```sh
cd Packages/TuckCore && swift run watch-demo
```

- A file is reported after its size and date have not changed for 5 seconds.
- Partial downloads (.crdownload, .download, .part and similar), empty files, hidden files, links and plain folders are ignored. Only the top level is watched.
- Each file is reported once, even if renamed later.
- Files already in the folder when watching starts are not reported. This includes files that arrived while the app was closed.
- A download that stalls under its final name for more than 5 seconds would look finished.
- Rules based on age will need a periodic check, which comes with background behavior in Step 9.

## Renaming

Change `APP_DISPLAY_NAME` in `Config/App.xcconfig`. Replace the placeholder bundle identifier in the same file before shipping.

## Principles

- Never permanently delete a file.
- Local by default: no account, no server, no analytics.
- No third-party dependencies.
- Document contents are only read by on-device AI.
