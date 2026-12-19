# Security and privacy

Accessibility is a broad macOS permission. Review the app you install before granting it.

Ledge processes pointer events, trackpad contacts and their estimated size, scroll gestures, held modifier flags and window information locally. It uses these to recognize gestures, post media keys and adjust windows. With Dock gestures enabled it reads the app URL under the pointer. It keeps up to 32 window references and their previous frames in memory.

For edge and corner gestures, Ledge asks macOS how long it has been since a key press or release. It does not subscribe to keyboard events, read the characters you type or store key timings.

Preferences live in the macOS defaults domain `local.rajin.Ledge`. On macOS 13 or later, the login toggle uses macOS Service Management. Ledge does not save a history of touches, take screenshots of other apps, send analytics or check a remote server. The optional documentation renderer captures its own settings window only. The separate maintainer script contacts Apple only when asked to notarize a release.

To stop gesture processing, choose **Pause Gestures** or quit Ledge. To revoke access, remove Ledge in System Settings under Privacy & Security.

## Report a security issue

Use the repository's private vulnerability reporting option if available. If it is unavailable, open a public issue asking the maintainer for a private channel. Keep exploit details and private data out of that issue.

Include the Ledge and macOS versions, hardware model, permission state, reproduction steps and impact in the private report. Remove personal paths, window titles, recordings and credentials.
