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
  <a href="https://ledge-mac.vercel.app">Website</a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="Docs/Gestures.md">Gesture guide</a>
</p>

Ledge lives in the menu bar. Start a slide near an edge and macOS shows its usual volume or brightness indicator. Start in the middle and the pointer moves as usual.

| Gesture | Default action |
| --- | --- |
| Slide up or down on the right | Adjust volume |
| Slide up or down on the left | Adjust display brightness |
| Slide across the top | Adjust the keyboard backlight |
| Slide across the bottom | Seek in supported players, or switch to skipping tracks |
| Double-tap the top right corner | Mute or unmute |

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/Images/TrackpadDark.svg">
    <img src="Docs/Images/TrackpadLight.svg" width="660" alt="Trackpad gestures: slide along the top for keyboard light, left for brightness, right for volume and bottom to seek five seconds in either direction.">
  </picture>
</p>

Ledge checks how much of the trackpad your hand covers and ignores broad touches. It also ignores edge slides and corner taps while you type and for 0.4 seconds afterward. Lift your hand and start a fresh slide. A second finger cancels the gesture until you lift. macOS handles scrolling.

Hold **Shift and Option** for finer volume and brightness changes. Open **General** to try Light, Medium or Strong haptics. Choose **Pause Gestures** from the menu bar to take a break.

## Install

Open the [latest release](https://github.com/rajin-khan/Ledge/releases/latest) and download the universal DMG. Drag Ledge into Applications, eject the disk image and open the installed app.

> [!NOTE]
> The first time you open Ledge, macOS may ask for Accessibility access. Click **Open Settings**, then turn on **Ledge** under **Privacy & Security → Accessibility**. Ledge uses this [permission](SECURITY.md) to send media keys and shortcuts and keep the pointer still during slides.

If macOS blocks the app before it opens, see the [installation guide](Docs/Installation.md#grant-access).

## Updates

Already using 1.5.0 or earlier? [Install the latest release](#install) once. From 1.6.0 on, choose **Check for Updates…** in the menu bar. Ledge also checks daily while running and asks before installing. To check only when you choose, turn off **Automatically check for updates** in General.

## Build from source

Use a Mac with a recent Xcode installation. Run these commands in the folder containing this README. The first build downloads [Sparkle 2.9.6](https://github.com/sparkle-project/Sparkle/releases/tag/2.9.6) from GitHub and verifies its SHA-256 checksum.

```sh
make test
make build
open .build/native/Ledge.app
```

To keep this build, quit Ledge and copy `.build/native/Ledge.app` to Applications. Open that copy before granting access.

## Compatibility and privacy

The Intel build targets macOS Catalina 10.15 and the Apple silicon build targets Big Sur 11. These are build targets. Support for macOS 10.15 through 12 is experimental. On those systems, use System Preferences to [open Ledge at login](Docs/Installation.md#open-at-login).

Ledge selects one trackpad at a time. Haptics need a compatible Force Touch trackpad. Support for brightness keys and seeking depends on the hardware and player.

Apple's private MultitouchSupport and MediaRemote interfaces can change between macOS releases. Ledge processes gestures locally. It has no accounts or analytics. Sparkle checks a signed update feed on Vercel and downloads updates from GitHub. [What Ledge reads and stores](SECURITY.md)

## Guides

[Gestures and shortcuts](Docs/Gestures.md) · [Contributing](CONTRIBUTING.md) · [Architecture](Docs/Architecture.md) · [Packaging and releases](Docs/Releasing.md) · [Changes](CHANGELOG.md)

## Credits

[Brink](https://github.com/MuhammadaliMS/brink-releases) inspired Ledge. I loved being able to change the volume just by sliding a finger along the edge of my trackpad. Thanks to [@MuhammadaliMS](https://github.com/MuhammadaliMS) for building it.

Ledge uses the [MIT license](LICENSE). Copyright © 2026 Rajin Khan.

The wordmark uses [Leckerli One](https://fonts.google.com/specimen/Leckerli+One) by Gesine Todt. The bundled typeface uses the [SIL Open Font License](Resources/OFL.txt).
