# Klack (simple edition)

A tiny, unofficial macOS menu bar app inspired by [tryklack.com](https://tryklack.com/):
it plays a mechanical-keyboard-style click sound every time you press a key,
anywhere on your Mac. Not affiliated with the original Klack.

This is a deliberately simple version:

- Lives in the menu bar only (no Dock icon, no windows).
- Plays a synthesized click for every keystroke — no bundled audio samples,
  so there's nothing to license. Sounds are generated on the fly from a
  short noise/tone burst shaped by a decay envelope, with a few random
  variants so it doesn't sound like a machine-gunned loop.
- Different, slightly tuned sounds for regular keys, Space, Return, Backspace,
  and modifier keys (Shift/Command/Option/Control/Caps Lock/Fn).
- Three sound styles: **Simple** (default — a quiet, minimal tap), **Clicky**
  (crisp click), and **Mechanical Keyboard** (a real switch-style "tick" +
  "thock", modeled as two layered, independently-decaying sounds).
- Volume presets (25/50/75/100%).
- One-click Enable/Disable toggle.

## Requirements

- macOS 12 (Monterey) or later.
- Xcode Command Line Tools (for `swift build`), or Xcode itself.
- Accessibility permission, since the app listens for key presses system-wide
  in order to play a sound no matter which app you're typing in.

## Project layout

```
Package.swift              SwiftPM manifest (executable target "Klack")
Sources/Klack/
  main.swift                App entry point (menu-bar-only NSApplication)
  AppDelegate.swift          Wires everything together, requests permission
  KeyTapMonitor.swift         Global key-down listener (CGEvent tap)
  KeySoundCategory.swift       Maps key codes -> sound category
  SoundEngine.swift             Synthesizes and plays click sounds
  SoundStyle.swift                Sound style presets (Simple/Clicky/Mechanical)
  StatusBarController.swift  Menu bar icon + menu (toggle, style, volume, quit)
Resources/Info.plist       App bundle Info.plist (LSUIElement = menu bar app)
Scripts/build_app.sh       Builds a release binary and packages it as Klack.app
```

## Run it (development)

```
swift run
```

The first time it runs, macOS will ask you to grant Accessibility access
(likely to your terminal app, since you're launching from the command line).
Grant it, and the app will start playing click sounds as you type. Click the
keyboard icon in the menu bar to change sound style, volume, or turn it off.

## Build a real .app bundle

For a nicer experience (and so the permission is granted to "Klack" itself,
not your terminal), package it as an app bundle:

```
./Scripts/build_app.sh
```

This produces `dist/Klack.app`. Copy it to `/Applications`, launch it, and
grant Accessibility access when prompted (System Settings > Privacy &
Security > Accessibility). The app has no Dock icon or menu bar quit
shortcut other than the one in its own menu — look for the keyboard icon
in the menu bar.

## How it works

- `KeyTapMonitor` creates a Quartz **event tap** (`CGEvent.tapCreate`) in
  listen-only mode to observe `keyDown` events system-wide, which is why
  Accessibility permission is required.
- `SoundEngine` uses `AVAudioEngine` with a small pool of `AVAudioPlayerNode`
  voices so overlapping fast typing doesn't cut sounds off. Each click is a
  procedurally generated `AVAudioPCMBuffer` (a filtered-noise "tick" transient
  layered with a decaying tonal "body"),
  parameterized per `SoundStyle` and `KeySoundCategory`.
- `StatusBarController` renders the `NSStatusItem` and its menu.

## Limitations (it's the "simple" edition)

- No custom/imported sound packs, no per-app rules, no launch-at-login toggle,
  no code signing/notarization — you're building and running it locally.
- Sounds are synthesized, not sampled from a real mechanical keyboard, so
  they're an approximation rather than a faithful recreation of any specific
  switch.
