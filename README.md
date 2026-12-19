<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/Images/LedgeDark.svg">
    <img src="Docs/Images/LedgeLight.svg" width="280" alt="Ledge">
  </picture>
</h1>
<p align="center">Slide a finger along your Mac's trackpad to change the volume, dim the screen or skip a song.</p>
<p align="center">macOS · Apple silicon and Intel · MIT</p>
<p align="center">
  <a href="https://github.com/rajin-khan/Ledge/releases/latest"><strong>Download Ledge</strong></a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="Docs/Gestures.md">Gesture guide</a>
</p>

> [!WARNING]
> Apple has not notarized the 1.4.2 downloads. macOS may block first launch. You can [build a local copy](#build-from-source) with Xcode.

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

## Install

Open the [latest release](https://github.com/rajin-khan/Ledge/releases/latest) and download the universal DMG. Drag Ledge into Applications, eject the disk image and open the installed app.

Click **Open Settings** and review the [Accessibility permission](SECURITY.md). Ledge uses it to send media keys, hold the pointer during slides and move windows. See the [installation guide](Docs/Installation.md) for permissions, updates and troubleshooting.

## Build from source

Use a Mac with a recent Xcode installation. Run these commands in the folder containing this README. The build downloads no dependencies.

```sh
make test
make build
open .build/native/Ledge.app
```

To keep this build, quit Ledge and copy `.build/native/Ledge.app` to Applications. Open that copy before granting access.

## Compatibility and privacy

The Intel build targets macOS Catalina 10.15 and the Apple silicon build targets Big Sur 11. These are build targets. Support for macOS 10.15 through 12 is experimental. On those systems, use System Preferences to [open Ledge at login](Docs/Installation.md#open-at-login).

Ledge selects one trackpad at a time. Haptics need a compatible Force Touch trackpad. Support for brightness keys and seeking depends on the hardware and player.

Apple's private MultitouchSupport and MediaRemote interfaces can change between macOS releases. Ledge processes gestures locally. It has no account, analytics, network client or automatic updater. [What Ledge reads and stores](SECURITY.md)

## Guides

[Gestures and shortcuts](Docs/Gestures.md) · [Contributing](CONTRIBUTING.md) · [Architecture](Docs/Architecture.md) · [Packaging and releases](Docs/Releasing.md) · [Changes](CHANGELOG.md)

Ledge uses the [MIT license](LICENSE). Copyright © 2026 Rajin Khan.

The wordmark uses [Leckerli One](https://fonts.google.com/specimen/Leckerli+One) by Gesine Todt. The bundled typeface uses the [SIL Open Font License](Resources/OFL.txt).
