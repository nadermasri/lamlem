<div align="center">

<img src="Design/logo.png" width="128" alt="Lamlem icon">

# Lamlem

**A tidy Downloads folder, without the tidying.**

Lamlem sorts new files on your Mac by rules you choose.<br>
You see what a rule will do before it runs, and you can undo it after.

[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)](#requirements)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-2dd4bf)](LICENSE)

[How it works](#how-it-works) · [Features](#features) · [Starter packs](#starter-packs) · [Privacy](#privacy) · [Install](#install) · [FAQ](#faq)

<img src="docs/images/rules.jpg" width="880" alt="Lamlem showing the rules for the Downloads folder, with a preview of the files they match">

</div>

> **This is an early version.** Start with a folder you don't mind it rearranging. The French and Arabic still need a check by native speakers.

## How it works

Think of Lamlem as someone standing next to your Downloads folder with a list of instructions you wrote.

1. **A file lands in the folder.** Lamlem waits until it has finished downloading.
2. **It goes down your rules from the top.** Is it a PDF? Is it from this website? Is it an invoice? The first rule that fits wins, and the rest are skipped.
3. **It does what that rule says**: move, copy, rename, tag, or send to the Trash.
4. **It writes down what it did**, so you can undo it.

If no rule fits, or Lamlem can't tell, the file stays where it is.

## Features

### Rules that read like sentences
"If the kind is PDF and the name contains invoice, move to Documents/Invoices." A rule can look at a file's name, kind, size, age, the website it came from, or the text inside a PDF. It can then move, copy, rename, tag or send the file to the Trash.

### Just describe it
Type *move PDF invoices to Documents/Invoices and rename them with the date*, and Lamlem fills in the rule for you to check. This works in English for now.

### It can tell an invoice from a receipt
A file called `scan0007.pdf` says nothing about what it is. On Macs with Apple Intelligence, Lamlem can read the document and recognize invoices, receipts, bank statements, contracts, resumes, lecture slides, assignments and research papers. It all happens on your Mac. It can be wrong sometimes, which is why there is a preview.

### New files, sorted as they arrive
Pick a folder such as Downloads and Lamlem sorts what lands there. You can close the window: it keeps working from the menu bar, and can open by itself when you log in. Files that were already there stay put, unless you click **Sort now** and agree to what it shows.

### In your menu bar
See what was tidied today, undo any of the last three changes, or pause for 15 minutes, an hour or until tomorrow. Files that arrive during a pause are sorted when it ends.

### No surprises
- **Live preview**: see which files a rule matches, and what would happen to each, while you write it.
- **Dry run**: check any rule without changing a thing.
- **Undo**: every change is listed by day. Take back one change, or everything from one run.
- **Nothing is replaced or permanently deleted**: if a name is taken, Lamlem adds a number. Unwanted files go to the Trash.

### At home on your Mac
Light and dark mode, keyboard shortcuts, and English, French and Arabic, including right-to-left layout.

### Smart sorting
`Screenshot 47.png` could be a lecture slide, a receipt or a boarding pass. Smart sorting looks inside the file and picks the folder that fits, down to the course and the kind of file.

- **Sure?** The file moves, and you can undo it.
- **Not sure?** The file stays, and **Sort now** shows its best guess for you to accept or change.
- **Nothing fits?** It suggests a new folder, such as Recipes. You can rename it, and it is only made if you agree.
- **It remembers** where you put files yourself, and treats similar ones the same way.

It uses Apple's model on your Mac, so nothing is uploaded. It can be wrong, and rules for exact things such as invoices still go first.

### People
*Coming in the next version.*

Name a person, add a few photos of them, and **Sort now** suggests their folder for new photos: "Maybe Sara?". Nothing moves until you accept. If Lamlem doesn't know someone, or sees several people you named, it asks where the photo should go.

It is off until you set it up, and needs a separate download. Photos and face data stay on your Mac, and one button deletes all the face data. It can be wrong, so only add people who are okay with it.

### Your own folders
Already keep folders by semester, course and type, such as `School/Fall 2026/CS 201/Lectures`? Show Lamlem the main folder. It works out what each level means, you correct anything it got wrong, and new files go to the right place. It looks for the course code or name in the file's name and, for PDFs, in the text. If it isn't sure, the file stays and you choose.

### See before you sort
**Sort now** is a gallery with a picture of every file and where it will go. Press Space to look inside one, so `Screenshot 47.png` is no longer a mystery. For any file you can choose something else: leave it, move it to another folder, or send it to the Trash.

### Suggestions

When files pile up, Lamlem offers a rule for them: screenshots, installers older than two weeks, files that share a word in their name, or files from the same website. You see the rule and what it would do before you save it. If you dismiss a suggestion, it does not come back for that folder.

Suggestions only look at file names, dates and download addresses, and all of it stays on your Mac.

You can also turn on a **weekly summary** in Settings: a notification on Mondays with what was sorted and what is ready to clean up.

## Starter packs

Ready-made rules, so you don't have to start from a blank page. Each pack shows exactly what it will do before you turn it on.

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
- Recognizing documents by their contents and Smart sorting need macOS 26 or newer with Apple Intelligence turned on. Smart sorting understands pictures best on macOS 27. Everything else works without it.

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
Not by itself. Lamlem only sorts files that arrive while it is running, in folders you added, by rules you turned on. For older files there is **Sort now**, which shows the full list and waits for your OK.

**What if a rule does something I didn't want?**<br>
Press Command-Z, or open Activity and undo that change or the whole run. If a file has been moved or replaced since, Lamlem leaves it alone and tells you why.

**Does closing the window stop it?**<br>
No, it stays in the menu bar. Quit it from there to stop sorting.

**What if two rules match the same file?**<br>
The one higher in the list wins. Drag rules to change their order.

**Does it use ChatGPT or another online AI?**<br>
No. Documents are only read by Apple's model on your Mac.

## More

Curious how it works, or want to build it yourself? See the [development notes](docs/DEVELOPMENT.md).

Lamlem is free software under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it, and changed versions you share have to stay open source too. Updates use [Sparkle](https://sparkle-project.org); see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Made by **Nader Al Masri** · [github.com/nadermasri](https://github.com/nadermasri)
