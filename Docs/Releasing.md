# Building a release

## Local packages

1. Update the marketing version and increment the build number in [Info.plist](../Resources/Info.plist). Use three numeric components for the version.
2. Update the [changelog](../CHANGELOG.md). Refresh screenshots or regenerate the icon if needed.
3. Run `make package` on macOS with Xcode and an SDK that supports both arm64 and x86_64.
4. Run `make verify` to repeat the archive checks.

The output folder is `dist/Ledge-<version>/`. It contains Ledge.app, a compressed DMG with an Applications shortcut, a ZIP of the app, and SHA256SUMS for the two archives. The verification script checks each architecture and its compiled minimum OS against Info.plist, bundle signatures, the license, the version, the shortcut and the app contents in both archives. It mounts the DMG read-only and ejects it afterward.

Local packaging uses ad hoc signatures. The first build downloads Sparkle and verifies the pinned checksum. Packaging makes no uploads. A development build can use a specific signing identity with `SIGN_IDENTITY="Apple Development: …" make build`. Keep personal builds separate from release artifacts.

## Publish a signed update

1. Increment CFBundleVersion as well as the display version. Add plain text bullets under the matching version in CHANGELOG.md. Run `make package` or the notarized build below.
2. Run `Scripts/appcast.sh` on the signing Mac. It verifies the archives and checks the public key against the Keychain account `local.rajin.Ledge`. It signs the ZIP and writes the signed feed to `site/appcast.xml`. Keep a secure backup of the signing key outside the repository. Losing the key means users may need a manual reinstall.
3. Update the version links in `site/index.html`. Commit the site and feed with the release. Never edit a signed feed by hand. If the ZIP changes, repeat step 2.
4. Publish the exact ZIP, DMG and checksums on GitHub under the corresponding v-prefixed tag. Compare the public assets with the local files before deploying `site/` on Vercel. The website and update feed deploy together.
5. Test **Check for Updates…** from the current build and a previous updater-enabled build. The first release with Sparkle is 1.6.0. Older builds need a manual install.

A fork needs its own feed, GitHub download URL, bundle ID and signing key. Use Sparkle's generate_keys tool with the new bundle ID as the account. Put only its public key in Info.plist.

## Developer ID distribution

For a notarized download, use an Apple Developer ID Application certificate and a Keychain profile for Apple's notary service. See Apple's [notarization requirements](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) and [command-line workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow).

The following command submits the app and disk image to Apple. Replace the example values with the certificate's exact common name and the existing profile name. Keep private keys, app-specific passwords and profiles out of the source tree.

```sh
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE="ledge-notary" \
./Scripts/package.sh --notarize
```

The script signs the universal app with the hardened runtime, submits a temporary ZIP, staples the app, then builds the final archives. It signs, submits and staples the DMG separately. If any step fails, inspect the notary log for that submission. A previous release with the same version can still exist in dist. Check the command's exit status and validate the actual files before publishing.

## Manual checks

- Install the downloaded build on a clean Mac. Check Gatekeeper and the first launch permission flow. Check the upgrade path from a previous release.
- Check both architectures and the older settings layout on real hardware. Record the OS versions and hardware tested. The executable targets Intel 10.15 and arm64 11.0. These targets fall below [Xcode 27.2's listed deployment range](https://developer.apple.com/support/xcode/). Keep older releases marked experimental until verified.
- Verify center movement, clicks and ordinary scrolling. Test each edge, the top right double-tap and the three haptic strengths.
- With the keyboard idle, try a broad palm on each edge and corner, then roll onto a fingertip without lifting. Check that gestures resume only after lifting. Test a normal thumb and a light fingertip separately.
- While typing, brush both side edges. Keep a finger down past the 400 ms delay and move again. Neither stroke should adjust a level or pulse. Lift and try a fresh slide, then type during a slide to verify cancellation.
- Check that a second finger cancels a slide. Scroll over a title bar and a Dock icon and verify Ledge leaves both alone.
- Check pause, resume, sleep, wake, login item registration and permission revocation.
- Confirm the release archives contain no personal certificate, developer paths or unrelated files. A public Developer ID signature should identify the intended publisher.
- For an ad hoc release, put a warning above the downloads explaining that macOS may block first launch. Link to the source build instructions.
- Publish the verified DMG, app ZIP and their matching SHA256SUMS together. Describe any untested configurations in the release notes.

Update the versioned DMG and release links in `site/index.html` when publishing. Deploy only `site/` to Vercel. Exclude .build and dist. No packaging step creates a repository or publishes a release.
