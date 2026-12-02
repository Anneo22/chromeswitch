# ChromeSwitch

[![checks](https://github.com/Anneo22/chromeswitch/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/Anneo22/chromeswitch/actions/workflows/checks.yml)

ChromeSwitch is a tiny macOS background app that gives Chrome one hotkey: **Option+C** brings Chrome to the front, and pressed again inside Chrome it jumps to your other Chrome window, **even when both windows are in full screen**.

I keep two Chrome windows in full screen and just wanted one key to switch between them. On my UK keyboard ⌘` did nothing, and macOS's own "next window" shortcut never reaches a full-screen window, because each one lives on its own desktop.

It is about 70 lines of Swift, with no dependencies and no Accessibility permission.

## Install

You need the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/Anneo22/chromeswitch.git
cd chromeswitch
make install
```

This builds `~/Applications/ChromeSwitch.app` and adds a LaunchAgent so it starts at login. The first time you switch windows, macOS asks whether ChromeSwitch may control Google Chrome: click **Allow**.

To remove it:

```sh
make uninstall
```

## What the key does

| Where you are | Option+C |
|---|---|
| Any other app | Brings Chrome to the front, launching it if needed |
| Chrome | Switches to the Chrome window you used before this one |

Pressing it repeatedly inside Chrome toggles between your two most recent windows, like ⌘Tab does for apps.

## How it works

The hotkey is registered with the Carbon [`RegisterEventHotKey`](https://developer.apple.com/documentation/carbon/1458413-registereventhotkey) API, which needs no Accessibility permission. Switching sends the Chrome process in front one Apple Event, the equivalent of AppleScript's `set index of window 2 to 1`, then activates it. macOS follows the window to its full-screen desktop, which is the part the built-in shortcut cannot do.

The event goes to that exact process rather than to "Google Chrome" by name. Test runners such as Playwright can start a second copy of Chrome, which may even take focus for a moment. ChromeSwitch tells yours apart because macOS started it (its parent process is `launchd`), while a test copy is a child of `node` or `python`, so the key never lands on the test copy.

## Limits

- **Two windows, not a list.** It toggles between the two most recent Chrome windows. With three or more, the others are reached through the Window menu.
- **Option+C is taken from typing.** On US and UK layouts Option+C types `ç`; with ChromeSwitch running it switches windows instead.
- **No conflict detection.** macOS lets two apps register the same hotkey without an error, so if a launcher such as Raycast or Alfred already uses Option+C, remove it there.
- **Chrome only, by default.** To use another key or browser, edit `browser`, `key` and `modifiers` at the top of [`main.swift`](main.swift) and run `make install` again. The browser must support AppleScript window ordering; only Chrome has been tested.
- Tested on macOS 27.

## License

[MIT](LICENSE)
