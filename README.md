# KeyWipe

Wipe your keyboard without typing garbage. KeyWipe locks the whole keyboard for 2 minutes so you can clean it. One click on a Chrome toolbar button starts it.

While locked, a small glass circle sits at the top right of the screen with the countdown. Drag it anywhere. Click **UNLOCK** in its centre to end early. After 2 minutes it unlocks by itself.

Windows only.

## What's in here

- `extension/`: the Chrome toolbar button (Manifest V3). Its ID is fixed at `edjdkghneeehlahcddegiiihefgmgcdf`, so the script always knows it.
- `script/KeyWipe.ahk`: the AutoHotkey v2 script that does the locking and draws the circle.
- Releases: `KeyWipe.exe` (the same script, compiled, no AutoHotkey needed) and `keywipe-extension.zip`.

## Setup

Do these one at a time.

### Option A: with the ready-made exe (no AutoHotkey)

1. Open the [latest release](../../releases/latest) and download `KeyWipe.exe` and `keywipe-extension.zip`.
2. Make a folder that will stay put, for example `C:\Tools\KeyWipe`, and move `KeyWipe.exe` into it.
3. Double-click `KeyWipe.exe` once. Windows may show "Windows protected your PC" because the exe isn't signed: click **More info**, then **Run anyway**. The lock starts; click **UNLOCK** to end it. This first run sets up the link to Chrome.
4. Unzip `keywipe-extension.zip` into its own folder, for example `C:\Tools\KeyWipe\extension`.
5. Go on to "Add the Chrome button" below.

### Option B: with the script

1. Install AutoHotkey v2 from [autohotkey.com](https://www.autohotkey.com/).
2. Download this repo (green **Code** button, then **Download ZIP**) and unzip it to a folder that will stay put.
3. Double-click `script\KeyWipe.ahk` once. The lock starts; click **UNLOCK** to end it. This first run sets up the link to Chrome.
4. Go on to "Add the Chrome button" below.

### Add the Chrome button

1. Open `chrome://extensions` in Chrome.
2. Turn on **Developer mode** (top right).
3. Click **Load unpacked** and pick the `extension` folder.
4. Click the puzzle-piece icon in the toolbar and pin **KeyWipe**.
5. Click the KeyWipe icon. The keyboard locks for 2 minutes.

If you move the script or exe to another folder, run it once by double-click from the new place so Chrome finds it again.

## What it can't block

- **Ctrl+Alt+Del**: Windows always handles it first.
- **Some laptop special keys**, such as the HP Omen key, can get through, because the laptop handles them below Windows.
- The mouse and touchpad keep working, so you can always click UNLOCK.

## How it works

The script swallows every key with an AutoHotkey `InputHook` for 120 seconds and draws the circle as a layered window with GDI+.

On each run it registers, for the current Windows user only:

- a `keywipe://` link that starts the lock, and
- a Chrome native messaging host `com.tatsat.keywipe` (files `keywipe-host.bat` and `keywipe-host.json` written beside the script), allowed only for this extension's ID.

The toolbar button calls that host, so Chrome starts the lock without any prompt.

## Building the exe yourself

Run **Build release** from the Actions tab and type the new version (like `v1.0.1`), or push a tag like that. The workflow compiles the script with Ahk2Exe on Windows and attaches the exe and the extension zip to a release.

## Note for anyone changing the extension

The `key` in `extension/manifest.json` fixes the extension ID. The matching private key (`extension-key.pem`) is kept out of this repo on purpose. Only needed if you want to pack a signed `.crx`; loading unpacked works without it.
