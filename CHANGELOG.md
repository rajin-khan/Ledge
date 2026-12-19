# Changelog

## 1.6.0

- Check for Updates… is now in the menu bar. Ledge checks daily while it runs and asks before installing. Turn off automatic checks in General.
- If you use 1.5.0 or earlier, install this release manually once.

## 1.5.0

- Removed two-finger title bar and Dock gestures, window tiling and shared divider resizing. Ledge no longer subscribes to scrolling or dragging, inspects windows or keeps a window history.
- Settings now has three tabs. Edges, Corners and General keep your existing preferences. If you assigned **Center window** to a corner, that corner now defaults to **None**. The other shortcuts still work.

## 1.4.2

- Added the Ledge wordmark and app version to General settings. The README logo follows the reader's light or dark theme.

## 1.4.1

- Use contact size to reject likely palms on edges and corners even when the keyboard is idle. Once the contact is too broad, lift before trying again.

## 1.4.0

- Ignore edge and corner gestures during typing and for 400 ms afterward. A rejected touch stays ignored until lift.
- Reject diagonal brushes, brief contacts, resting hands that start moving later and widely separated taps. A separate mouse click no longer blocks the next slide.
- Lower the deployment targets to Catalina 10.15 on Intel and Big Sur 11 on Apple silicon. Add a simpler settings layout for macOS 12 and earlier. These older releases still need hardware testing.

## 1.3.0

- Added a smiling trackpad icon and a matching menu bar symbol.
- Filtered out repeated motion frames when a touch starts away from an edge. Disabled gestures now need fewer mouse event subscriptions.
- Fixed overlapping tiles on displays with odd pixel dimensions and rejected stale contact events.
- Added universal app, ZIP and DMG builds, archive checks and developer guides.

## 1.2

- Added Light, Medium and Strong haptic feedback with a Try button. Ledge remembers the selected strength.

## 1.1

- Added haptic previews and controls for feedback patterns and timing. Version 1.2 replaced those controls with strength.

## 1.0

- Introduced trackpad edge controls, corner shortcuts, window placement, divider dragging and Dock gestures.
