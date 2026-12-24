<div align="center">

<img src="Design/logo.png" width="128" alt="Lamlem icon">

# Lamlem

**A tidy Downloads folder, without the tidying.**

Lamlem looks through a messy folder and shows you where everything should go.<br>
You accept a group with one click, and you can undo it after.

[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)](#requirements)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-2dd4bf)](LICENSE)

[How it works](#how-it-works) · [Features](#features) · [Privacy](#privacy) · [Install](#install) · [FAQ](#faq)

<img src="docs/images/clean-up.jpg" width="880" alt="Lamlem showing the Downloads folder in groups: files for a course, for Travel and for Nature, and extra copies for the Trash, each with an Accept button">

</div>

> **This is an early version.** Start with a folder you don't mind it rearranging. The French and Arabic still need a check by native speakers.

## How it works

1. **Answer two questions.** Which folder gets messy? Where do your things live? Pick your main folders, such as School, Documents and Pictures, all at once. That's the whole setup.
2. **See it sorted into groups.** "6 files to CS 201." "2 extra copies to the Trash." Open a group to see every file in it, and take out any that don't belong.
3. **Accept.** One group at a time, or all of them. Each one has its own Undo.
4. **Answer what's left.** When Lamlem isn't sure, it shows you one file at a time, big enough to recognize, with its best guess one press of Return away. Files it has no idea about don't become questions. They just stay where they are, unless you want to go through them.

Nothing moves until you accept it. If you like the results, turn on **Sort new files automatically**, and Lamlem takes care of new files by itself whenever it is sure.

## Features

### It looks inside
`Screenshot 47.png` could be a lecture slide, a receipt or a boarding pass. On Macs with Apple Intelligence, Lamlem looks inside the file and picks the folder that fits, down to the course and the kind of file. If nothing fits, it suggests a new folder, such as Recipes, which is only made if you agree. It can be wrong, which is why you see everything first.

It uses Apple's model on your Mac, so nothing is uploaded. The first look at a full folder takes a few seconds for each file it has to look into.

### It knows your folders
Already keep folders by semester, course and type, such as `School/Fall 2026/CS 201/Lectures`? Lamlem recognizes that and puts new files in the right place. It looks for the course code or name in the file's name and in the text of PDFs, so this part works without Apple Intelligence.

### It finds the clutter
Exact copies and installers you downloaded more than two weeks ago are offered for the Trash. Copies are compared by what is in them, not by name, and one of each always stays.

### It learns from you
Put a file somewhere yourself, and similar ones get the same suggestion next time. Answer for all your screenshots at once, or choose **Keep here** and Lamlem won't ask about that file again.

### In your menu bar
Close the window and Lamlem keeps working from the menu bar. See what was tidied today, undo any of the last three changes, or pause for 15 minutes, an hour or until tomorrow. It can open by itself when you log in.

### No surprises
- **Undo**: every change is listed by day in History. Take back one change, one group, or everything you just accepted.
- **Nothing is replaced or permanently deleted**: if a name is taken, Lamlem adds a number. Unwanted files go to the Trash.

### At home on your Mac
Light and dark mode, keyboard shortcuts, and English, French and Arabic, including right-to-left layout.

## Advanced

You don't need any of this, but it's there if you want exact control. Open it with the sliders button in the window.

### Rules that read like sentences
"If the kind is PDF and the name contains invoice, move to Documents/Invoices." A rule can look at a file's name, kind, size, age, the website it came from, or the text inside a PDF. It can then move, copy, rename, tag or send the file to the Trash.

### Just describe it
Type *move PDF invoices to Documents/Invoices and rename them with the date*, and Lamlem fills in the rule for you to check. This works in English for now.

### It can tell an invoice from a receipt
A file called `scan0007.pdf` says nothing about what it is. On Macs with Apple Intelligence, Lamlem can read the document and recognize invoices, receipts, bank statements, contracts, resumes, lecture slides, assignments and research papers. It all happens on your Mac. It can be wrong sometimes, which is why there is a preview.

### Test before you trust
See which files a rule matches, and what would happen to each, while you write it. A dry run checks any rule without changing a thing. The first rule that fits a file wins, and your own exact rules go before Lamlem's guesses.

### People
*Planned for a later version.*

Name a person, add a few photos of them, and Lamlem suggests their folder for new photos: "Maybe Sara?". Nothing moves until you accept. If Lamlem doesn't know someone, or sees several people you named, it asks where the photo should go.

It is off until you set it up, and needs a separate download. Photos and face data stay on your Mac, and one button deletes all the face data. It can be wrong, so only add people who are okay with it.

### Suggestions

When files pile up, Lamlem offers a rule for them: screenshots, installers older than two weeks, files that share a word in their name, or files from the same website. You see the rule and what it would do before you save it. If you dismiss a suggestion, it does not come back for that folder.

Suggestions only look at file names, dates and download addresses, and all of it stays on your Mac.

You can also turn on a **weekly summary** in Settings: a notification on Mondays with what was sorted and what is ready to clean up.

### Starter packs

Ready-made rules, for common things. Each pack shows exactly what it will do before you turn it on.

| Pack | What it does |
|---|---|
| **Invoices and receipts** | Adds the date to the name and files them in Documents |
| **Screenshots** | Gathers them in Pictures/Screenshots |
| **Installers and archives** | Moves installers older than 14 days to the Trash, and archives to Documents/Archives |
| **Student** | Sorts lecture slides, assignments and research papers |
| **Photos and videos** | Moves them to Pictures and Movies |

<p align="center">
  <img src="docs/images/packs.jpg" width="640" alt="The Invoices and receipts pack, showing its rules and the files it matches">
</p>

## Privacy

- No account, no server, no analytics.
- Your files and what is in them never leave your Mac.
- Lamlem can only open the folders you give it, and Settings lets you take any of them back.
- The only thing it goes online for is app updates, which are signed. It checks by itself only if you agree.

## Requirements

- macOS 14 or newer. So far it has only been tested on macOS 27.
- Looking inside files needs macOS 26 or newer with Apple Intelligence turned on, and works best with pictures on macOS 27. Without it, Lamlem goes by names and your rules, and asks you more often.

## Install

With [Homebrew](https://brew.sh):

```bash
brew tap nadermasri/lamlem
```

```bash
brew trust nadermasri/lamlem
```

```bash
brew install --cask lamlem
```

Or download the zip from the [latest release](https://github.com/nadermasri/lamlem/releases/latest) and drag Lamlem to Applications.

### Opening it the first time

Lamlem is not notarized by Apple yet, so macOS blocks it at first:

1. Open Lamlem, and close the warning.
2. Go to **System Settings > Privacy & Security** and scroll down.
3. Click **Open Anyway** next to the message about Lamlem.

## FAQ

**Will it touch the files I already have?**<br>
Only when you click **Accept** or answer a question about them. Sorting automatically is off until you turn it on, and then only covers files that arrive while Lamlem is running.

**What if it does something I didn't want?**<br>
Press Command-Z, or open History and undo that change or the whole run. If a file has been moved or replaced since, Lamlem leaves it alone and tells you why.

**Does closing the window stop it?**<br>
No, it stays in the menu bar. Quit it from there to stop it completely.

**What if two rules match the same file?**<br>
The one higher in the list wins. Drag rules to change their order.

**Does it use ChatGPT or another online AI?**<br>
No. Documents are only read by Apple's model on your Mac.

## More

Curious how it works, or want to build it yourself? See the [development notes](docs/DEVELOPMENT.md).

Lamlem is free software under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it, and changed versions you share have to stay open source too. Updates use [Sparkle](https://sparkle-project.org); see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Made by **Nader Al Masri** · [github.com/nadermasri](https://github.com/nadermasri)
