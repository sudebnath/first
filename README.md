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

## Troubleshooting: no sound at all

If clicks played before but stopped after a rebuild, it's almost always
Accessibility permission, not the audio code:

1. **Launch it and wait ~1 second.** On launch Klack plays one click on its
   own, independent of key monitoring. If you hear *that* but nothing while
   typing, the audio path is fine and the key tap isn't receiving events
   (permission issue, below). If you hear *nothing at all*, check your Mac's
   output device/volume first, then see "Still nothing" below.
2. **Check the menu.** Click the keyboard icon in the menu bar — is
   "Enabled" checked?
3. **Check Accessibility permission**: System Settings > Privacy & Security
   > Accessibility. Rebuilding an unsigned binary can make macOS silently
   drop this grant even though Klack still shows up (possibly still
   checked) in the list. Toggle it off, quit Klack (`killall Klack`), toggle
   it back on, and relaunch. If Klack isn't there at all, launch it once and
   wait for the system prompt.
4. If a rebuild keeps resetting the permission, either re-approve it after
   every build, or give Klack a stable signing identity so macOS treats
   every build as the same app:
   ```
   # One-time setup: Keychain Access > Certificate Assistant > Create a
   # Certificate... > name it "Klack", Identity Type: Self Signed Root,
   # Certificate Type: Code Signing.
   ```
   `Scripts/build_app.sh` automatically signs with a certificate named
   "Klack" if one exists in your keychain; otherwise it falls back to
   ad-hoc signing (which still needs periodic re-approval).

### Still nothing (including the launch click)

- Check System Settings > Sound > Output — right device selected, not muted.
- Run `swift run` from Terminal instead of the packaged app, and watch the
  terminal output — `SoundEngine` logs `Klack: failed to create NSSound...`
  or `Klack: NSSound failed to play...` if sound creation/playback itself is
  failing, which is otherwise invisible in a menu-bar-only app.

## How it works

- `KeyTapMonitor` creates a Quartz **event tap** (`CGEvent.tapCreate`) in
  listen-only mode to observe `keyDown` events system-wide, which is why
  Accessibility permission is required.
- `SoundEngine` renders each click as raw 16-bit PCM samples (a filtered-noise
  "tick" transient layered with a decaying tonal "body", parameterized per
  `SoundStyle` and `KeySoundCategory`), wraps them in a minimal in-memory WAV
  header, and plays them with `NSSound` — a small pool of pre-rendered
  `NSSound` instances per key category so overlapping fast typing doesn't cut
  sounds off.
- `StatusBarController` renders the `NSStatusItem` and its menu.

## Limitations (it's the "simple" edition)

- No custom/imported sound packs, no per-app rules, no launch-at-login
  toggle, no notarization — you're building and running it locally (the
  build script does ad-hoc or self-signed local code signing, just enough
  for Accessibility permission to work).
- Sounds are synthesized, not sampled from a real mechanical keyboard, so
  they're an approximation rather than a faithful recreation of any specific
  switch.
