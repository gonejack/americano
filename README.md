# Americano

Americano keeps your Mac awake while it is idle. It lives in the menu bar and runs on macOS 13 or later. It uses Swift, AppKit, and IOKit with no third-party dependencies.

## Install

Download the Apple silicon ZIP from [GitHub Releases](https://github.com/gonejack/americano/releases/latest). Unzip it, move `Americano.app` to Applications, and open it. For help with a security warning, see [If macOS blocks the app](#if-macos-blocks-the-app).

## If macOS blocks the app

Americano is signed locally and has not been notarized by Apple. On first launch, macOS may say it cannot verify the developer. Only proceed if you trust the copy you downloaded from [Americano’s releases](https://github.com/gonejack/americano/releases).

> If macOS says the app is damaged or will harm your Mac, stop. Discard that copy and [review Apple’s guidance](https://support.apple.com/en-us/102445) before trying again.

**Choose just one option.** Expand the method that suits your Mac to see its instructions.

<details>
<summary><strong>Allow Americano in System Settings</strong></summary>

1. Try opening `Americano.app` in Applications, then dismiss the warning.
2. Go to **System Settings → Privacy & Security** and scroll to **Security**.
3. Find the message about Americano and click **Open Anyway**. Authenticate if prompted and confirm that you want to open the app.

The button is available for [about an hour after a blocked launch](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). If it has disappeared, try opening Americano again.

</details>

<details>
<summary><strong>Open from Finder</strong> (macOS 13 or 14 only)</summary>

Control-click `Americano.app` in Applications, choose **Open**, then confirm with **Open**. [On macOS 15 and later](https://developer.apple.com/news/?id=saqachfa), use System Settings instead.

</details>

<details>
<summary><strong>Verify and open Americano in Terminal</strong></summary>

Download the ZIP and its matching `.sha256` file to Downloads. This example checks version 1.0.

```sh
cd ~/Downloads
shasum -a 256 -c Americano-1.0-macOS-arm64.zip.sha256
```

For other versions, substitute the filename from that release. An `OK` result means the ZIP matches the published checksum. If the check fails, discard the ZIP and download it again.

If you trust the source and macOS only warns about an unidentified developer, you can remove the quarantine attribute from the copy you extracted from the verified ZIP and moved to Applications.

```sh
xattr -d com.apple.quarantine /Applications/Americano.app
open /Applications/Americano.app
```

</details>

<details>
<summary><strong>Build from source</strong> (requires Xcode or Command Line Tools)</summary>

With Xcode or the Command Line Tools installed, you can build and launch Americano directly from Terminal.

```sh
git clone https://github.com/gonejack/americano.git
cd americano
make run
```

This builds and opens `dist/Americano.app`. See [Build and test](#build-and-test) for more options.

</details>

## Start a session

Open `Americano.app` and click the coffee cup in the menu bar. Americano has no Dock icon.

- Choose **Indefinitely**, **10 Minutes**, **30 Minutes**, or **1**, **2**, **4**, **8**, or **12 Hours**.
- For a different duration, choose **More → Custom Duration** and enter 1 to 1,440 minutes.
- A full cup means Americano is keeping your Mac awake. The cup is empty when Americano is inactive or paused. Choosing another duration starts a new timer immediately.
- Select **Deactivate** or quit Americano to resume normal idle sleep. Timed sessions end automatically.

## Menu bar countdown

**Preferences → Advanced → Show countdown** is on by default. The indicator appears beside the cup while a session is in progress.

<img src="Docs/menu-bar.png" width="336" alt="The cup appears idle, active indefinitely, with 3 hours 59 minutes left, and with 9 minutes 59 seconds left.">

| Time remaining | Format | Example |
| --- | --- | --- |
| One hour or more | `hh:mm` | `02:15` means 2 hours and 15 minutes |
| Less than one hour | `mm:ss` | `09:45` means 9 minutes and 45 seconds |
| Indefinitely | `∞` | The session has no time limit |

The countdown freezes while a session is paused. Ending the session or turning off **Show countdown** hides the time or ∞. You can still open the menu to see the remaining time, including seconds.

## Preferences

Click the cup and choose **Preferences**. If Americano is already running, opening the app again also brings up Preferences. Press **⌘O** in that window to open the coffee menu.

- **General** lets you launch Americano at login, activate it at launch, and toggle a session with a left click. All three options start off. With left-click activation enabled, right-click or Control-click the cup to open the menu.
- **Shortcuts** lets you record a global shortcut such as **⌃⌥A**. Use Control, Option, or Command with a letter, number, or space. Press Escape to cancel or click the clear button to remove a shortcut.
- **Advanced** sets the default duration for shortcuts, left clicks, and activation at launch. You can also show the countdown, dim the inactive cup, allow the display to sleep, pause while the screen is locked, or stop when switching to battery power.

Americano follows the macOS language preference order. It supports English and Simplified Chinese, with English as the fallback. Choose **More → Appearance** to switch between dark, light, and system appearance.

## Sleep behavior

**Allow display to sleep** lets the screen turn off while your Mac keeps working. **Pause while screen is locked** releases the sleep assertions and freezes the timer until you unlock the screen. **Deactivate when switching to battery** ends the session when your Mac switches from external power to battery.

Americano leaves your system power settings unchanged. Closing the lid, choosing Sleep manually, or reaching a critically low battery level can still put your Mac to sleep.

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

## Publish a release

The [Release workflow](https://github.com/gonejack/americano/actions/workflows/release.yml) runs on GitHub Actions. It tests the tagged source, builds the Apple silicon app on macOS, verifies the unzipped app, and publishes the ZIP and its SHA-256 checksum to GitHub Releases.

1. Update `CFBundleShortVersionString` and increment `CFBundleVersion` in `Support/Info.plist`. Commit and push the changes to `main`.
2. Create and push a matching version tag. For example, for version `1.1`, run `git tag -a v1.1 -m "Americano 1.1"` followed by `git push origin v1.1`.
3. Check the workflow run and verify the assets on [GitHub Releases](https://github.com/gonejack/americano/releases).

To publish an existing tag that has no release, open **Actions → Release → Run workflow** on `main` and enter the tag. The workflow checks out that tag and verifies its version before building.
