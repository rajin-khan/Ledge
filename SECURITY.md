# Security and privacy

Accessibility is a broad macOS permission. Review the app you install before granting it.

Ledge processes trackpad contacts, their estimated size, mouse clicks and held modifiers locally. It uses Accessibility to send media keys and shortcuts. With pointer hold enabled, it also checks mouse movement to keep the pointer still during slides. Ledge does not read the contents of other apps, inspect their windows or intercept scrolling.

For edge and corner gestures, Ledge asks macOS how long it has been since a key press or release. It does not subscribe to keyboard events, read the characters you type or store key timings.

Preferences live in the macOS defaults domain `local.rajin.Ledge`. On macOS 13 or later, the login toggle uses macOS Service Management. Ledge does not save a history of touches, take screenshots of other apps, or send analytics. The optional documentation renderer captures its own settings window only. The separate maintainer script contacts Apple only when asked to notarize a release.

## Update checks

Sparkle requests [the update feed](https://ledge-mac.vercel.app/appcast.xml) on launch when due and roughly daily while running. Turn off **Automatically check for updates** in General to use only the manual menu command. Pausing gestures leaves this preference unchanged.

Vercel receives the feed request. GitHub serves the ZIP when you choose to update. These requests expose your IP address and standard request headers, including version information. System profiling is off. Ledge sends no gestures, key activity or settings.

Ledge requires a signed feed and verifies the ZIP signature before extraction. The public key ships in Info.plist. This check is separate from Apple notarization. The public builds use ad hoc signatures without hardened runtime because macOS cannot match Team IDs for ad hoc frameworks. Certificate-signed builds use hardened runtime.

To stop gesture processing, choose **Pause Gestures** or quit Ledge. To revoke access, remove Ledge in System Settings under Privacy & Security.

## Report a security issue

Use [GitHub's private reporting form](https://github.com/rajin-khan/Ledge/security/advisories/new). Keep vulnerability details and private data out of public issues.

Include the Ledge and macOS versions, hardware model, permission state, reproduction steps and impact in the private report. Remove personal paths, window titles, recordings and credentials.
