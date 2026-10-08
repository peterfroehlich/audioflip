# AudioFlip 🔃

A tiny macOS menu bar app that flips your audio output between preconfigured devices with a single click.

- **Left-click** the menu bar icon → flip to the next output device. The rotation glyph inverts (arrows ↔ filled tile with arrows knocked out) to show the current state.
- **Hover** the icon → tooltip with the name of the current output device.
- **Right-click** (or ⌃-click) → choose a configured output device directly, or open **Preferences…** / **Quit**. The active output has a checkmark; disconnected devices are shown as unavailable and disabled.
- **Keyboard shortcut** → set a system-wide hotkey in Preferences and flip from anywhere, without touching the menu bar.
- **Preferences** → pick the devices to cycle between, set the flip shortcut, toggle launch-at-login, and read the installed version at the bottom.

Menu-bar only — no Dock icon.

## Requirements

- macOS 13 (Ventura) or later
- Apple Silicon

## Install (prebuilt)

Grab the latest `.zip` from [Releases](../../releases/latest), unzip, and move it into place:

```sh
mv AudioFlip.app /Applications/
xattr -dr com.apple.quarantine /Applications/AudioFlip.app   # ad-hoc signed, not notarized
open /Applications/AudioFlip.app
```

Without the `xattr` step Gatekeeper refuses to launch it (right-click → **Open** → **Open** works too).

## Build

```sh
./build.sh
```

Produces `build/AudioFlip.app` (ad-hoc signed). To install:

```sh
cp -r build/AudioFlip.app /Applications/
open /Applications/AudioFlip.app
```

> Launch-at-login works reliably only from a stable location such as `/Applications`.

## Usage

1. Right-click the 🔃 icon → **Preferences…**
2. Pick at least two output devices (in the order you want to cycle through them).
3. Optionally set a **Flip shortcut** — click the recorder, press a combo (a modifier is required), then trigger it from any app. **Delete**/**Backspace** while recording clears it; **Esc** cancels. The **Clear** button removes it too.
4. Optionally enable **Launch AudioFlip at login**.
5. Left-click the icon (or press your shortcut) to flip. Each flip advances to the next available device and toggles the glyph.

### When devices come and go

AudioFlip resolves your configured devices to what's actually connected on every click:

- **Nothing configured yet** (first run) → it prompts you and opens Preferences.
- **All configured devices unplugged** → it beeps and does nothing.
- **Only one configured device available** (e.g. notebook off its HDMI dock) → it switches to that device if you weren't already on it, otherwise beeps. No nagging dialog.
- **Two or more available** → normal flip to the next one.

## Design notes

- **Devices are stored by UID**, not by CoreAudio device ID. IDs change across reboots and re-plugs; UIDs are stable, so your selection survives.
- **Supports more than two devices.** The device list is ordered; flipping advances to the next connected device in that order. Preferences starts with two slots and has **Add Device** / **Remove Last**.
- **State is derived, not counted.** The "current" device is found by reading the live default output on each click, not a stored counter — so unplugging and replugging can't desync the flip.
- **Missing devices stay configured.** A device you selected while it was connected is never removed from your list when it's unplugged — Preferences keeps showing it by name as `… (unavailable)` (last-seen names are cached). It's simply skipped while disconnected and rejoins the cycle the moment it reappears.
- **Global shortcut** uses Carbon `RegisterEventHotKey`, which fires without requiring Accessibility permission. A combo already claimed by another app or the system is rejected with an alert, and the saved shortcut is reverted.
- **Launch-at-login** uses `SMAppService` (macOS 13+).

## Project layout

| Path | Role |
|------|------|
| `Sources/AudioFlip/main.swift` | Entry point; sets accessory (menu-bar-only) activation policy |
| `Sources/AudioFlip/AppDelegate.swift` | Status item, click routing, flip logic, icon state |
| `Sources/AudioFlip/MenuBarIcon.swift` | Draws the menu-bar rotation glyph (template image; normal + inverted/knockout states) |
| `Sources/AudioFlip/AudioDeviceManager.swift` | CoreAudio: enumerate output devices, get/set default |
| `Sources/AudioFlip/PreferencesWindowController.swift` | Device slot list + flip-shortcut recorder + launch-at-login UI |
| `Sources/AudioFlip/ShortcutRecorderButton.swift` | Button that records a key combo and renders it as `⌃⌥⇧⌘`+key |
| `Sources/AudioFlip/HotKeyManager.swift` | Carbon global hotkey registration (fires flip from anywhere) |
| `Sources/AudioFlip/Settings.swift` | `UserDefaults` persistence (device UIDs, icon state, hotkey) |
| `Sources/AudioFlip/LoginItem.swift` | `SMAppService` launch-at-login toggle |
| `Sources/AudioFlip/AppInfo.swift` | Reads the bundle version strings shown in Preferences |
| `Info.plist` | Bundle metadata (`LSUIElement`, icon, min OS) |
| `scripts/generate_icon.swift` | Draws the rotation arrows on a gradient tile into an `.iconset` → `AppIcon.icns` |
| `build.sh` | Builds icon, compiles release binary, assembles + signs `.app` |
| `.github/workflows/release.yml` | Tag `v*` → builds on a macOS arm64 runner, zips the `.app`, publishes a GitHub Release |
| `.github/release-notes.md` | Install instructions prepended to every release body |

## Cutting a release

```sh
git tag v1.1.0 && git push origin v1.1.0
```

The workflow stamps the tag into `CFBundleShortVersionString`, builds, and attaches
`AudioFlip-<version>-arm64.zip` plus a `.sha256` to the release. Autogenerated commit notes
are appended below the install instructions. `workflow_dispatch` does the same but leaves
the release as a **draft** — useful for a dry run.

## License

GPL-3.0 license
