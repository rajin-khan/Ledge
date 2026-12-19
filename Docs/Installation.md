# Install and update Ledge

The universal app targets macOS 10.15 on Intel and macOS 11 on Apple silicon. Treat versions before macOS 13 as experimental. A successful build cannot confirm how a specific trackpad or macOS release handles gestures.

## Choose one copy

Find the DMG, ZIP and SHA256SUMS on the [releases page](https://github.com/rajin-khan/Ledge/releases). The 1.6.0 downloads have ad hoc signatures and lack Apple notarization. macOS may block the first launch. To check a download, run `shasum -a 256` followed by its filename and compare the result with the matching line in SHA256SUMS.

- **DMG**. Open the disk image, drag Ledge onto Applications and eject the image.
- **ZIP**. Extract the archive and move Ledge.app to Applications.
- **Source**. Run `make test` and `make build` in the top-level source folder. Copy `.build/native/Ledge.app` to Applications. Finder's Go to Folder shortcut is Shift-Command-G.

A personal installation can use `~/Applications`. Keep a single installed copy. The menu bar icon looks like a smiling trackpad. Ledge runs without a Dock icon. Opening the app again brings up Settings.

## Grant access

1. Launch the installed copy and click **Open Settings**.
2. In **Privacy & Security**, enable Ledge under **Accessibility** or **Device Control and Data Access**. On macOS 12 or earlier, open **System Preferences → Security & Privacy → Privacy → Accessibility**. Review the macOS permission prompt before approving it.
3. Return to Ledge. When the permission message disappears, start a short downward slide near the right edge. The volume indicator should appear on an adjustable audio output.

If macOS blocks a downloaded build, check where it came from. A local ad hoc signature verifies the bundle's integrity but cannot identify a public distributor. Use a notarized build or compile the source yourself.

## Open at login

On macOS 13 or later, use **General → Open at login** in Ledge. On earlier systems, open **System Preferences → Users & Groups**, select your account, choose **Login Items** and add the installed Ledge.app with the plus button.

## Update

From 1.6.0, choose **Check for Updates…** from the menu bar. To check manually only, turn off **Automatically check for updates** in General. Otherwise, Ledge checks about once a day while running. Choose Install Update to download the new version, then follow the prompt to relaunch.

If you use 1.5.0 or earlier, install a newer release manually once. You can also use these steps if an update fails.

Quit from the menu bar, replace the old app in the same folder, then reopen it. Ledge keeps its preferences in the same domain across releases. A change of signing identity can invalidate an existing Accessibility entry even when the switch looks on.

If the warning stays visible after restarting, select only **Ledge** in the permission list, remove that entry with the minus button and use the plus button to add the installed copy. Authenticate in the macOS prompt. Reopen Ledge if necessary.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Two actions per gesture | Quit other utilities that bind the same edge or corner. |
| Slide ignored after typing | Pause for 0.4 seconds, lift and start a new slide parallel to the edge. |
| Accidental changes | Narrow Edge width, limit where side gestures start, or require Fn or Option. |
| Trackpad unavailable | Connect the trackpad, click Retry, then relaunch if the active device changed. |
| No haptics | Enable haptic feedback in General and click Try with a finger on the trackpad. Check the system trackpad settings. |
| Seeking has no effect | Choose Skip tracks. Some players ignore relative seek commands. |

## Uninstall

Turn off **Open at login** in General or remove Ledge from Login Items on older systems. Quit Ledge and remove its Accessibility entry. Move Ledge.app to the Trash. To erase the saved settings as well, run the following command after quitting. This resets all of Ledge's preferences.

```sh
defaults delete local.rajin.Ledge
```
