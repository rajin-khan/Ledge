# Contributing to Ledge

Start with a gesture you can reproduce. For example, "a second finger changes the volume during a scroll" is easier to test than "scroll feels wrong."

## Local setup

Use a Mac with Xcode selected as the active developer directory. The deployment targets are 10.15 on Intel and 11.0 on Apple silicon. Use availability checks for newer APIs. Use a recent Xcode to build, even if the test Mac runs an older OS. The build uses Swift in Swift 5 language mode, Clang, and the macOS SDK. The first app build fetches Sparkle from GitHub and verifies its checksum. Gesture tests run offline. Forks should replace the feed URL and public key before distribution.

```sh
make test
make build
open .build/native/Ledge.app
```

Quit other copies of Ledge first. Tests run without Accessibility permission. For manual testing, grant access only to the app you built and trust. If the grant stops working after rebuilding, see [installation](Docs/Installation.md).

The [macOS workflow](https://github.com/rajin-khan/Ledge/actions/workflows/macos.yml) runs `make package` on pull requests and pushes to main. It runs the tests, builds both architectures and checks the app in the ZIP and mounted DMG. It does not publish downloads.

## Where to work

| Change | Start here |
| --- | --- |
| Edge movement, corner taps or activation thresholds | [Recognizer.swift](Sources/Core/Recognizer.swift) |
| New preferences or saved settings | [Options.swift](Sources/Core/Options.swift) and [Settings.swift](Sources/App/Settings.swift) |
| Trackpad input or haptics | [Touch.c](Sources/Platform/Touch.c) and [ContactFilter.h](Sources/Platform/ContactFilter.h) |
| Icon or menu bar drawing | [Icon.swift](Tools/Icon.swift) and [MenuMark.swift](Sources/App/MenuMark.swift) |

## Landing page

The [site](site/) folder contains the static Vercel site. Open `site/index.html` to preview it. Satoshi loads from Fontshare. No JavaScript or package installation is required. Test the download link and narrow screens when changing the page.

## Proposing changes

- Keep changes small. Explain which gesture should start, which should cancel and how to reproduce both.
- Add a failing case to the relevant test before fixing a bug. Use synthetic positions and times. Never attach raw touch streams or screenshots of personal windows.
- Keep new settings optional. Test old preference data, disabled controls and the default configuration.
- Run `make test` and `make build`. Use `make format` with Xcode's swift-format and clang-format. Review formatting changes before submitting.
- For visual changes, use `make screenshots` in a desktop session. It draws default settings in a separate build. Use `make icon` after changing the icon renderer.
- Include the macOS version, architecture, trackpad model and the checks you actually ran. Mention anything untested.

Read the [architecture notes](Docs/Architecture.md) before changing input handling. See [security reporting](SECURITY.md) for sensitive reports. Source contributions use the [MIT license](LICENSE).

Please follow the [code of conduct](CODE_OF_CONDUCT.md) in issues and pull requests.
