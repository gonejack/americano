<!--suppress HtmlDeprecatedAttribute -->
<p align="center">
  <img src="Docs/AppIcon.png" width="144" height="144" alt="Americano app icon">
</p>

<h1 align="center">Americano</h1>

<p align="center">
  Americano keeps your Mac awake while it is idle. It lives in the menu bar and runs on macOS 13 or later. It uses Swift, AppKit, and IOKit with no third-party dependencies.
</p>

<p align="center">
  <a href="https://github.com/gonejack/americano/releases/latest"><img src="https://img.shields.io/github/v/release/gonejack/americano?style=flat-square" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-black?style=flat-square&amp;logo=apple" alt="macOS 13 or later">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-blue?style=flat-square" alt="Apple Silicon (arm64)">
</p>

<p align="center">
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a>
</p>

## Screenshots

<p align="center">
  <img src="Docs/menu-bar.png" width="336" alt="The cup appears idle, active indefinitely, with 3 hours 59 minutes left, and with 9 minutes 59 seconds left.">
</p>

## Features

- Keeps your Mac awake from the menu bar with no Dock icon
- Choose **Indefinitely**, **10 Minutes**, **30 Minutes**, or **1**, **2**, **4**, **8**, or **12 Hours**
- Set a custom duration from 1 to 1,440 minutes with **More → Custom Duration**
- A full cup means Americano is keeping your Mac awake; the cup is empty when Americano is inactive or paused
- Choosing another duration starts a new timer immediately
- Menu bar countdown that shows `hh:mm`, `mm:ss`, or `∞` and freezes while a session is paused
- Global keyboard shortcuts such as **⌃⌥A**, using Control, Option, or Command with a letter, number, or space
- Optional launch at login, activation at launch, and left-click session toggle (all off by default)
- Configurable default duration for shortcuts, left clicks, and activation at launch
- Options to show the countdown, dim the inactive cup, allow the display to sleep, pause while the screen is locked, and stop when switching to battery power
- Follows the macOS language preference order, supports English and Simplified Chinese, and falls back to English
- Dark, light, and system appearance options via **More → Appearance**
- Built with Swift, AppKit, and IOKit with no third-party dependencies

## Download and install

1. Open the [latest release](https://github.com/gonejack/americano/releases/latest).
2. Download the Apple silicon `.zip` file.
3. Unzip it, then drag `Americano.app` into your **Applications** folder.
4. Open Americano from Applications. If macOS shows a security warning, see the next section.

## If macOS blocks the app

Americano is signed locally and has not been notarized by Apple. On first launch, macOS may say it cannot verify the developer.

The exact steps depend on your macOS version. After allowing the app once, you can open it normally.

### Option 1: Use Terminal (recommended)

If you are comfortable using Terminal, this is the quickest way to clear the warning:

```sh
xattr -dr com.apple.quarantine /path/to/Americano.app
```

Replace the path if the app is somewhere else, then open the app normally.

### Option 2: Allow in System Settings

1. Try to open `Americano.app` in Applications, then dismiss the warning.
2. Open **System Settings › Privacy & Security**.
3. Scroll down to **Security**.
4. Next to the message about Americano, click **Open Anyway**. Authenticate if prompted and confirm that you want to open the app.

### Option 3: Clone and build from source

With Xcode or the Command Line Tools installed, you can build and launch Americano directly from Terminal:

```sh
git clone https://github.com/gonejack/americano.git
cd americano
make run
```

This builds and opens `dist/Americano.app`. See [Build and test](#build-and-test) for more options.

> If `swiftc` is not available, install the command line tools first with `xcode-select --install`.

## Usage

1. Open `Americano.app`. Americano has no Dock icon; click the coffee cup in the menu bar.
2. Choose **Indefinitely**, **10 Minutes**, **30 Minutes**, or **1**, **2**, **4**, **8**, or **12 Hours**. For a different duration, choose **More → Custom Duration** and enter 1 to 1,440 minutes.
3. Choose another duration at any time to start a new timer immediately.
4. Select **Deactivate** or quit Americano to resume normal idle sleep. Timed sessions end automatically.

### Menu bar countdown

**Preferences → Advanced → Show countdown** is on by default. The indicator appears beside the cup while a session is in progress.

| Time remaining | Format | Example |
| --- | --- | --- |
| One hour or more | `hh:mm` | `02:15` means 2 hours and 15 minutes |
| Less than one hour | `mm:ss` | `09:45` means 9 minutes and 45 seconds |
| Indefinitely | `∞` | The session has no time limit |

The countdown freezes while a session is paused. Ending the session or turning off **Show countdown** hides the time or ∞. You can still open the menu to see the remaining time, including seconds.

### Preferences

Click the cup and choose **Preferences**. If Americano is already running, opening the app again also brings up Preferences. Press **⌘O** in that window to open the coffee menu.

- **General** lets you launch Americano at login, activate it at launch, and toggle a session with a left click. All three options start off. With left-click activation enabled, right-click or Control-click the cup to open the menu.
- **Shortcuts** lets you record a global shortcut such as **⌃⌥A**. Use Control, Option, or Command with a letter, number, or space. Press Escape to cancel or click the clear button to remove a shortcut.
- **Advanced** sets the default duration for shortcuts, left clicks, and activation at launch. You can also show the countdown, dim the inactive cup, allow the display to sleep, pause while the screen is locked, or stop when switching to battery power.

Americano follows the macOS language preference order. It supports English and Simplified Chinese, with English as the fallback. Choose **More → Appearance** to switch between dark, light, and system appearance.

### Sleep behavior

**Allow display to sleep** lets the screen turn off while your Mac keeps working. **Pause while screen is locked** releases the sleep assertions and freezes the timer until you unlock the screen. **Deactivate when switching to battery** ends the session when your Mac switches from external power to battery.

Americano leaves your system power settings unchanged. Closing the lid, choosing Sleep manually, or reaching a critically low battery level can still put your Mac to sleep.

## Requirements

- macOS 13.0 or later
- Apple Silicon (arm64)
- Xcode or the Command Line Tools with Swift support (only needed to build from source)

## Known limitations

- Americano is signed locally and is not notarized by Apple, so the first launch may show a security warning; see the steps above.
- Closing the lid, choosing Sleep manually, or reaching a critically low battery level can still put your Mac to sleep.
- Launch at login requires moving the app to Applications and opening it from there before enabling the option.

## Uninstall

1. Quit Americano from its menu.
2. Remove any Americano entry from **System Settings › General › Login Items & Extensions** (called **Login Items** on older macOS versions).
3. Delete `Americano.app` from Applications.
4. Optionally remove the saved preferences, which macOS does not delete automatically:

```sh
defaults delete local.americano.Americano
```

This removes `~/Library/Preferences/local.americano.Americano.plist`, which stores your preferences, default duration, and shortcut.

## Build and test

Install Xcode or the Command Line Tools with Swift support. Run these commands from the project root.

```sh
make app    # Build and locally sign dist/Americano.app for this Mac
make run    # Build and open Americano
make test   # Run Swift Testing, including AppKit and IOKit integration tests
```

The build uses an ad hoc signature and has no Apple notarization. For launch at login, move the app to Applications and open it from there before enabling the option.

To activate the default duration for a single launch, quit Americano first, then run the following command. It leaves your launch preferences unchanged.

```sh
open dist/Americano.app --args --start
```

To inspect active power assertions, run `pmset -g assertions | rg Americano`. An active session normally holds one system assertion and one display assertion. Allowing display sleep keeps only the system assertion. Deactivating releases both.
