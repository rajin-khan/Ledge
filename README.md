<p align="center">
  <img src="Docs/Images/Icon.png" width="112" alt="A smiling silver trackpad">
</p>
<h1 align="center">Ledge</h1>
<p align="center">Slide a finger along your Mac's trackpad to change the volume, dim the screen or skip a song.</p>
<p align="center">macOS 10.15+ on Intel · 11+ on Apple silicon · Swift and C · MIT</p>

<p align="center">
  <img src="Docs/Images/Edges.png" width="410" alt="Ledge edge assignments, width and sensitivity settings">
</p>

Ledge lives in the menu bar. Start a slide near an edge and macOS shows its usual volume or brightness indicator. Start in the middle and the pointer moves as usual.

| Gesture | Default action |
| --- | --- |
| Slide up or down on the right | Adjust volume |
| Slide up or down on the left | Adjust display brightness |
| Slide across the top | Adjust the keyboard backlight |
| Slide across the bottom | Seek in supported players, or switch to skipping tracks |
| Double-tap the top right corner | Mute or unmute |
| Swipe with two fingers over a title bar | Preview a tile, then lift to place the window |
| Swipe with two fingers over a Dock icon | Show, hide or cycle through the app's windows |

Ledge checks how much of the trackpad your hand covers and ignores broad touches. It also ignores edge slides and corner taps while you type and for 0.4 seconds afterward. Lift your hand and start a fresh slide. Ordinary clicks and scrolling still work.

Hold **Shift and Option** for finer volume and brightness changes. Open **General** to try Light, Medium or Strong haptics. Choose **Pause Gestures** from the menu bar to take a break.

## Get started

The easiest way to try the source is to build locally with Xcode's command line tools. Run these commands in the folder containing this README.

```sh
make test
make build
open .build/native/Ledge.app
```

For a permanent install, quit Ledge, copy the app to Applications and open that copy before granting access. If you have a DMG, drag Ledge onto the Applications shortcut, eject the disk image and open Ledge from Applications.

**First launch.** Click **Open Settings** and allow Ledge in the Accessibility list under Privacy & Security. Some macOS versions call this **Device Control and Data Access**. Ledge uses this permission to send media key events, hold the pointer during slides and move windows.

Local builds use ad hoc signatures. macOS may block downloaded copies without Developer ID notarization. Build from reviewed source or use a notarized release. See the [installation guide](Docs/Installation.md) for updates and permission issues.

## Compatibility and privacy

The Intel build targets macOS Catalina 10.15 and the Apple silicon build targets Big Sur 11. These are build targets. Support for macOS 10.15 through 12 is experimental. On those systems, use System Preferences to [open Ledge at login](Docs/Installation.md#open-at-login).

Ledge selects one trackpad at a time. Haptics need a compatible Force Touch trackpad. Support for brightness keys and seeking depends on the hardware and player.

Apple's private MultitouchSupport and MediaRemote interfaces can change between macOS releases. Ledge processes gestures locally. It has no account, analytics, network client or automatic updater. [What Ledge reads and stores](SECURITY.md)

## Guides

[Gestures and shortcuts](Docs/Gestures.md) · [Contributing](CONTRIBUTING.md) · [Architecture](Docs/Architecture.md) · [Packaging and releases](Docs/Releasing.md) · [Changes](CHANGELOG.md)

Released under the [MIT license](LICENSE). Copyright © 2026 Rajin Khan.
