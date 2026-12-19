# How Ledge handles a gesture

## Touch input

[Touch.c](../Sources/Platform/Touch.c) resolves MultitouchSupport at runtime. It selects the first device whose reported surface dimensions match a trackpad. The callback reads the contact ID, phase, coordinates and size before returning. Only the callback uses size. It never queues the driver's buffer.

[ContactFilter.h](../Sources/Platform/ContactFilter.h) runs on the device callback thread. A stroke starting in the middle forwards its first contact and lift. It skips intervening movement. A second finger or a contact size above 2.0 cancels tracking until lift. The size field is a driver estimate, separate from pressure. The [contact layout](https://github.com/pqrs-org/Karabiner-Elements/blob/main/src/apps/MultitouchExtension/src/MultitouchPrivate.h) and [initial cutoff](https://github.com/pqrs-org/Karabiner-Elements/blob/main/src/apps/MultitouchExtension/src/UserSettings.swift) follow Karabiner-Elements. Zero and nonfinite readings leave the typing and motion checks in place. An atomic value carries the active edge width and a generation number. Pausing disables delivery. A configuration change invalidates queued frames.

[Input.swift](../Sources/Platform/Input.swift) processes accepted contacts on the main queue. It drops frames older than 250 milliseconds and ignores stale generations. It subscribes to mouse movement only for pointer hold, to drags for dividers and to scroll events for window or Dock gestures. For a potential edge or corner gesture, it asks Quartz for elapsed time since the last key down and key up. It subtracts the queued frame's age so delayed delivery cannot shorten the 400 ms guard. It never requests a keyboard event stream. Center touches and rejected strokes skip further timing queries.

## Recognition and output

[Recognizer.swift](../Sources/Core/Recognizer.swift) takes normalized coordinates, timing and modifier state. The bottom left is the origin. Keyboard activity cancels a stroke until lift, including across a long gap in contact frames. A slide must move at least 3.5% of an axis within 450 ms. The initial movement along that axis must be at least 1.7 times the drift across it. Ledge waits at least 28 ms before locking the axis. Double-taps must land close together with a gap of at least 35 ms. A gesture stops when it moves too far away from the edge. The recognizer returns a key, an action or a seek request. It makes no system calls to perform these actions.

[SystemControls.swift](../Sources/Platform/SystemControls.swift) posts media key events, opens system tools and requests relative seek through MediaRemote. It falls back to AppKit feedback if the trackpad actuator is unavailable. The fallback patterns can feel different. The driver bridge opens and closes an actuator per pulse because some controllers accept only one pulse per handle.

## Window gestures

[Windows.swift](../Sources/Platform/Windows.swift) checks the element under the pointer at the start of a two-finger scroll. A title bar gesture uses a nonactivating preview panel. Releasing commits the selected frame. A Dock gesture acts on the application associated with the icon. Ordinary scrolling passes through. [Placement.swift](../Sources/Core/Placement.swift) calculates frames in Accessibility coordinates and uses one rounded split per axis.

## Preferences and lifecycle

[Settings.swift](../Sources/App/Settings.swift) stores encoded options in UserDefaults. [Options.swift](../Sources/Core/Options.swift) validates array counts and numeric ranges. Older files without a strength setting use Medium. The Open at login toggle uses SMAppService on macOS 13 and later. Older versions use a scrollable settings layout and point to the system Login Items list. Sleep and inactive sessions suspend gestures. The permission timer runs only while the settings window is visible and waiting for access.

## Known limits

Private Apple interfaces can change or disappear. Test each macOS release on real hardware. The software uses a single selected trackpad and can require a relaunch after changing devices. Window sizing depends on the target app's Accessibility implementation. A successful synthetic test cannot establish physical haptic strength or compatibility with a specific media player.
