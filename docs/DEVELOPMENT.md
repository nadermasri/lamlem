# Developing Lamlem

How the app is built, tested and released. For what it does, see the [README](../README.md).

## Status

Steps 1 to 10 of 12 done: the main window, the rule engine with on-device PDF understanding, folder watching, safe actions with a log, undo with an Activity screen, the rule editor, starter packs with the welcome screens, access to real folders, the menu bar, and suggestions with a weekly summary. Also done: smart sorting by content, the Clean up screen, file previews, and sorting into the user's own folder structure. The latest release is 0.4.0, on GitHub and Homebrew. It is not notarized.

The app works on folders the user picks. Previews use sample files, recreated each time.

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
| `Lamlem/Screens/` | Clean up (the main window), setup, the Advanced window with rules, the editor and packs, Activity and the menu bar |
| `Lamlem/Text/` | Rules, plans, packs and activity in plain language |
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
- Folders can be typed as paths inside the home folder, or chosen with the folder picker.
- Rules are saved in one JSON file in the app's container. If it cannot be read, it is kept under another name.

## Starter packs and welcome screens

- A new install has no rules. The packs are defined in `StarterPack.swift` and add ordinary rules to a folder.
- Rules already in a folder come first and win. The screenshot rules always go ahead of the photo rules, since a screenshot is also an image.
- Without Apple Intelligence, packs recognize documents by words in the file name.
- The setup screen shows once. Help > Welcome to Lamlem opens them again. To force them: `open -n Lamlem.app --args -hasFinishedSetup NO`.

## Folder access

- Folders come from the system's folder picker. `FolderLibrary` keeps a security-scoped bookmark for each one in `folders.json`, in the app's container, readable only by the user.
- `AllowedFolders` is the single check for what may be used. The planner holds a file if its destination is not allowed, and new files held that way are tried again once it is.
- Only files that arrive while the app is running are sorted. **Clean up** covers the rest, and runs exactly the plans it showed.
- Files that Lamlem placed itself, by a rule or an undo, are never treated as new (`PlacedFiles`).
- Undo from the Trash works in the sandbox, also after a relaunch. Tested on macOS 27 only.
- To work on sample files instead, in a debug build: `open -n Lamlem.app --args -sampleFiles YES`.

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

## Running in the background

- Closing the window leaves the app in the menu bar, without a Dock icon (`AppDelegate`). Opening the app again brings the window back.
- **Open Lamlem at login** is off by default and uses `SMAppService`. A launch at login opens no window.
- Folder changes come from macOS (FSEvents), so nothing polls while folders are quiet.
- New files that cannot be sorted yet are kept in `waiting.json` in the app's container, so they survive a quit: files that arrived during a pause, files whose destination is not allowed, and files that a rule will take once they are older.
- Waiting files are tried again at launch, when a pause ends, when a folder is allowed, and about once an hour.
- A file waiting for its age can only be taken by an age rule that was on when it arrived. Files that were already in the folder still need **Clean up**.
- Files that arrive while the app is not running are not noticed. **Clean up** covers them.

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
- Restoring from the real Trash inside the sandboxed app was tested by hand on macOS 27. The automated tests use a stand-in folder.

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

## Suggestions

`PatternSuggester` counts what the files without a rule have in common. It needs 5 screenshots, 3 installers older than 14 days, 4 files sharing a word, or 5 files from one website. Another suggester can replace it through the `Suggester` protocol, which passes names, dates and download addresses but no file contents.

- Rules that read documents are not run while looking, to save power. If such a rule's name contains the suggested word, the suggestion is dropped.
- Searches run in the background after files arrive, rules change or the app comes to the front.
- The weekly summary is off until it is turned on, because macOS has to ask for permission. **Clean up…** opens the Clean up screen, so nothing moves without a look first.

## The user's own folders

**My folders** adds one ordinary rule with the action `.file(FilingSystem)`, ahead of the folder's other rules.

- `FilingSystem.guess` reads folder names (up to 5 levels) and marks each level as a semester or year, a course or project, a kind of file, or something else. The user can change this. One level must be a course or project.
- `Filer` looks for the course code or name in the file name, then in the PDF text. The kind of file (exams, assignments, lectures and so on) comes from words in English, French and Arabic. On-device AI is asked only if those leave it open and there are at least 200 characters to read.
- If the course is clear but the folder is not, the file is held and the reason is shown. If no course fits, the next rule gets its turn.
- It never creates course folders.

## Smart sorting

One ordinary rule with the action `.sortByContent(SmartSorting)`. New ones go ahead of broad rules (all images) and behind exact ones (invoices, My folders).

1. `OnDeviceFolderChooser.describe` reads the text, or looks at a thumbnail, and returns what the file is about, its field and its kind.
2. `choose` picks a folder from that description alone. It never sees the file's own words, so instructions hidden in a file cannot steer it, and it can only answer with a folder from the list.
3. A second question checks that the file belongs there. Without a yes, the file is held with a suggestion.
4. `SmartFiler` picks the folder inside a course (Lectures, Assignments) by the kind of file. With more than 40 folders it asks for the area first.

- Past semesters are left out when the folder names show which one is current.
- New folders are suggestions (`HoldReason.suggestsFolder`). Automatic sorting never makes them.
- Choices made in Clean up are kept in `learned.json` in the app's container: a short description and the folder. **Forget** in Settings empties it.
- Pictures need macOS 27. On macOS 26, or when the model refuses a picture, text recognition and image labels are used instead. The first such picture after a launch took about 40 seconds in testing.
- Live previews and the weekly summary do not run it, since it takes 2 to 3 seconds for each file.
- If Apple Intelligence is not available, the other rules take over.
- Tried on 32 made-up files and system pictures while it was being tuned. It moved none to a wrong folder and asked about the ones it was unsure of. That is a small set, so expect mistakes with real files.

## People

Not released yet. `MainModel.offersPeople` hides it until the face model can be downloaded.

A rule with the action `.sortByPerson(PeopleSorting)`. It goes ahead of Smart sorting and broad rules, and behind exact ones.

1. `OnDeviceFaceReader` finds faces with Vision, puts each one upright (`FaceAlignment`) and turns it into 512 numbers with the face model. Faces much smaller than the largest one are left out.
2. `PeopleFinder` compares them with the examples of each named person. Below 0.45, or with two people within 0.05 of each other, nobody is named.
3. The rule only ever holds a file (`.suggestsPerson`, `.severalPeople`, `.unknownPerson`), so there is no way for it to move a photo by itself. Pictures without a face go on to the next rule.

- The model is AuraFace v1 by fal (Apache 2.0), converted by `scripts/face-model.py`. macOS finds faces but does not say whose they are, and apps cannot read the names in Photos.
- The app has no network access, so the user downloads the model in the browser and adds the file. `FaceModel` accepts only the file with the checksum it was tested with.
- To publish it, make a GitHub release with the tag `face-model-1` and attach `Lamlem-face-model-1.aar`. Mark it as not the latest release, since the update feed is read from the latest one. This has to happen before an app version with People is released.
- Face data is in `people.json` in the app's container, readable only by the user's account. Photos the user puts in a person's folder in Clean up are added as examples if they show exactly one face. **Delete all face data** removes the file, any damaged copies and the rules.
- Tried on 18 photos with 22 faces of what appear to be four people. Different people scored up to 0.41 and the same person from 0.47. Many photos were near copies, so this says little about relatives, side views or larger groups. The threshold needs a larger test before photos are ever moved without asking.
- The makers of the model say it was trained on commercial data, without naming the sources, and that it may work less well for some ethnicities. Face data also has special privacy laws in some places. Both need a lawyer's look before the app is sold.

## Clean up and previews

- `Tidy` holds one folder's files and what could happen to each. `TidyKind` puts the plans in groups; lectures and assignments of one course are one group. Accepting runs exactly the plans shown, as one run in the log, so each group has its own undo.
- It looks twice: first by rules, copies and age, then inside the files that need it. It starts over whenever files moved, rules changed or a folder was allowed. Answers already found are kept.
- Copies (`CopyFinder`) are compared byte by byte, and again right before one goes to the Trash, against wherever the original is by then. Files that are only in iCloud are skipped, so nothing is downloaded.
- Only files with something to go on become questions (`isWorthAsking`): a suggested folder, a similar file put away before, or one the user took out of its group. The rest are listed together and can be gone through one by one.
- Receipts and invoices always share one new folder, since the model names one after each shop.
- A new folder for one file is asked about. For two or more it is a group.
- Files kept with **Keep here** are in `kept.json` in the app's container.
- The folders chosen in the setup become an ordinary Smart sorting rule in every folder being cleaned up, and a My folders rule if they are clearly sorted by semester or kind of file. Both can be changed in the Advanced window.
- New files are only sorted on arrival in folders listed under `automaticFolders` in the app's settings. Folders that already had rules before 0.4.0 are added on the first launch.
- Choices made by hand are logged under one rule, "Chosen by you", and can be undone like any other change.
- Thumbnails come from Quick Look (`ThumbnailLoader`) and are kept in memory only.
- `FolderPicker` opens one picker at a time. In 0.1.0, extra clicks while macOS was slow to show the picker opened more of them, and each froze the app for a minute.

## Releasing

Releases are ad-hoc signed until there is an Apple Developer account. Then:

- Get a Developer ID certificate and set `SIGN_IDENTITY` and `NOTARY_PROFILE`. Without them, macOS blocks the first launch on other Macs.

The update key was made with `scripts/update-key.swift`. Its private half is in `~/.lamlem/sparkle_private_key`, outside this repository. Without it, installed copies cannot be updated.

Release files go on this repository's GitHub releases, and the cask goes in [homebrew-lamlem](https://github.com/nadermasri/homebrew-lamlem).

For each release, raise `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in the project and run `./release.sh`. It makes the zip, the signed appcast and the Homebrew cask in `build/release`, and prints the publishing commands. It publishes nothing.

To install:

```sh
brew tap nadermasri/lamlem
brew trust nadermasri/lamlem
brew install --cask lamlem
```

## Principles

- Never permanently delete a file.
- Local by default: no account, no server, no analytics. Update checks download a file from GitHub, and are automatic only if you agree.
- One third-party dependency: Sparkle 2.11.0, for updates.
- Document contents are only read by on-device AI.
