# Lamlem

<img src="Design/logo.png" width="128" alt="Lamlem logo">

A Mac app that organizes folders such as Downloads, Desktop and Screenshots using simple rules.

## Status

Steps 1 to 6 of 12 done: the main window, the rule engine with on-device PDF understanding, folder watching, safe actions with a log, undo with an Activity screen, and the rule editor. Updates and Homebrew packaging are set up, but nothing has been released.

The app works on sample files in its own container, recreated at each launch. Rules you make are kept. Your own folders come with folder access in Step 10.

## Requirements

- macOS 14 or later (so far only built on macOS 27.3)
- Xcode 27.3

## Build and run

Open `Lamlem.xcodeproj` in Xcode, choose the Lamlem scheme and press Command-R.

From Terminal:

```sh
xcodebuild -project Lamlem.xcodeproj -scheme Lamlem -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Debug/Lamlem.app
```

## Layout

| Path | Contents |
|---|---|
| `Config/` | Display name, bundle identifier, update settings and entitlements |
| `Packages/LamlemCore/` | Rule engine (`LamlemCore`) and on-device AI (`LamlemIntelligence`) |
| `Design/` | Logo, the source for the app icon sizes |
| `Lamlem/App/` | App entry point, menus, window state and updater |
| `Lamlem/DesignSystem/` | Spacing, radius, color, type and motion tokens |
| `Lamlem/Resources/` | Asset catalog and String Catalog (English, French, Arabic) |
| `Lamlem/SampleData/` | Sample files, folders and starting rules |
| `Lamlem/Screens/` | Main window, inspector, rule editor and Activity |
| `Lamlem/Text/` | Rules, plans and activity in plain language |
| `Lamlem/Previews/` | Preview gallery |

## Previewing the design

Open `Lamlem/Previews/PreviewGallery.swift` in Xcode and show the canvas (Option-Command-Return). It has light, dark, Arabic, French and empty-folder previews.

To run the built app in Arabic, right to left:

```sh
open -n build/Build/Products/Debug/Lamlem.app --args -AppleLanguages "(ar)" -AppleTextDirection YES -NSForceRightToLeftWritingDirection YES
```

The French and Arabic strings need review by a native speaker before release.

## Tests

```sh
cd Packages/LamlemCore && swift test
```

Tests only use temporary folders. One test sends its own small file to the real Trash and takes it back out. The tests that call Apple's model are skipped on Macs without Apple Intelligence.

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

## Editing rules

- Command-N makes a rule. Double-click a rule, or press Command-E, to edit it. Command-D is a dry run.
- Drag rules to reorder them, or use Option-Command-Up and Down.
- The preview shows the files a rule would act on now. Files taken by a rule higher in the list are not shown.
- "Describe it" fills in the editor from a short English sentence. It looks for keywords and does not use AI.
- Folders are typed as paths inside the sample files for now. A folder picker comes with folder access.
- Rules are saved in one JSON file in the app's container. If it cannot be read, it is kept under another name.

## Watching folders

To try it on a new temporary folder:

```sh
cd Packages/LamlemCore && swift run watch-demo
```

- A file is reported after its size and date have not changed for 5 seconds.
- Partial downloads (.crdownload, .download, .part and similar), empty files, hidden files, links and plain folders are ignored. Only the top level is watched.
- Each file is reported once, even if renamed later.
- Files already in the folder when watching starts are not reported. This includes files that arrived while the app was closed.
- A download that stalls under its final name for more than 5 seconds would look finished.
- Rules based on age will need a periodic check, which comes with background behavior in Step 9.

## Changing files safely

- Every run can be a dry run, which changes and logs nothing.
- A file that changed or disappeared after planning is left alone.
- Moves and copies never replace a file, even one that appears at the last moment. A number is added instead.
- Trash uses the system Trash. Nothing is permanently deleted, except the app's own copy when a copy or a move to another disk fails partway.
- Moving to another disk copies the file, then puts the original in the Trash.
- If one step fails, the remaining steps for that file are skipped.
- Missing destination folders are created.

Each change is written to a log (one JSON object per line) before it happens, and completed afterwards with the file's real location. If the log cannot be written, the change is not made. An entry that was started but never completed means the app stopped midway.

## Undo

- One change or a whole run can be undone. Command-Z undoes the latest change that can be.
- Changes to the same file are undone newest first.
- Undo never replaces a file. If the original name is taken, a number is added.
- Undoing a copy puts the copy in the Trash, unless it was edited since. Undoing tags removes only the tags that were added.
- If the file was moved, deleted or replaced since, nothing is changed and the reason is shown. Saving a file from some apps replaces it, which counts as replaced.
- Not yet tested: restoring from the real Trash inside the sandboxed app. This is due in Step 10 with permissions.

## Renaming

Change `APP_DISPLAY_NAME` in `Config/App.xcconfig`. The bundle identifier in the same file must not change after the first release.

## Security

- The app runs in the App Sandbox with the hardened runtime. It can only reach files the user picks, plus its own container.
- The app itself has no network access. In builds made by `build.sh`, only Sparkle's separate downloader goes online, in its own sandbox with no access to files outside it.
- The update feed and each update must be signed with a key that never enters this repository. Changed feeds are refused.
- Text taken from documents is cleaned before it is used in a file name.
- Name patterns that would run practically forever are stopped, and the file is left alone.
- macOS download warnings (quarantine) stay on files that are moved or copied.
- Without an Apple Developer ID, `build.sh` has to turn off library validation so Sparkle can load. Developer ID builds keep it on.

## Releasing

Not done yet. Before the first release:

1. Run `swift scripts/update-key.swift create` once. Back up `~/.lamlem/sparkle_private_key`: without it, installed copies cannot be updated. Commit the change to `Config/App.xcconfig`.
2. Choose where release files live. Updates and Homebrew both need public downloads, so a private repository will not work for them.
3. For a build that opens normally on other Macs, get a Developer ID certificate, then set `SIGN_IDENTITY` and `NOTARY_PROFILE`.

For each release, raise `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in the project and run `./release.sh`. It makes the zip, the signed appcast and the Homebrew cask in `build/release`, and prints the publishing commands. It publishes nothing.

Once published, installing will look like this:

```sh
brew tap nadermasri/lamlem
brew trust nadermasri/lamlem
brew install --cask lamlem
```

Until a build has an update key, it has no "Check for Updates" command.

## Principles

- Never permanently delete a file.
- Local by default: no account, no server, no analytics. Update checks download a file from GitHub, and are automatic only if you agree.
- One third-party dependency: Sparkle 2.11.0, for updates.
- Document contents are only read by on-device AI.

## License

Copyright (C) 2026 Nader Al Masri

Lamlem is free software, released under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it. If you share a changed version, it has to stay open source under the same license.

Updates use [Sparkle](https://sparkle-project.org). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
