import AppKit
import ApplicationServices

final class Input {
    static let shared = Input()
    let windows = Windows()
    private var gestures = Recognizer()
    private var options = Options()
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var lastFrame = 0.0
    private var eventMask: CGEventMask = 0
    private var generation: UInt32 = 0
    private var active = false
    private var lastTick = 0.0
    private var lastSeek = 0.0
    private var observing = false
    var failed: (() -> Void)?
    func suspend() {
        generation &+= 1
        configureContacts(0, generation)
        active = false
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        gestures = Recognizer()
        windows.cancel()
    }
    func configure(_ value: Options) -> String? {
        if options != value {
            generation &+= 1
            gestures = Recognizer()
            windows.cancel()
        }
        options = value
        if value.paused {
            suspend()
            return nil
        }
        var types: [CGEventType] = [.leftMouseDown, .rightMouseDown]
        if value.holdPointer { types.append(.mouseMoved) }
        if value.dividers { types += [.leftMouseDragged, .leftMouseUp] }
        if value.dock || value.windows { types.append(.scrollWheel) }
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        if let tap, !CFMachPortIsValid(tap) || mask != eventMask {
            if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
            CFMachPortInvalidate(tap)
            self.tap = nil
            self.source = nil
        }
        if tap == nil {
            eventMask = mask
            guard
                let port = CGEvent.tapCreate(
                    tap: .cgSessionEventTap, place: .headInsertEventTap,
                    options: .defaultTap, eventsOfInterest: mask,
                    callback: { _, type, event, _ in
                        let input = Input.shared
                        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                            input.suspend()
                            DispatchQueue.main.async { input.failed?() }
                        } else if input.handle(type, event) {
                            return nil
                        }
                        return Unmanaged.passUnretained(event)
                    }, userInfo: nil)
            else {
                suspend()
                return "Allow Accessibility access, then reopen Ledge."
            }
            tap = port
            source = CFMachPortCreateRunLoopSource(nil, port, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
        if !observing {
            let status = attachTrackpad { count, id, x, y, t, token in
                DispatchQueue.main.async {
                    let input = Input.shared
                    guard token == input.generation else { return }
                    input.frame(count, id, Double(x), Double(y), t)
                }
            }
            observing = status == 0
            if !observing {
                suspend()
                return "Trackpad unavailable. Connect a trackpad and retry."
            }
        }
        configureContacts(Float(value.width), generation)
        active = true
        return nil
    }
    func wake() {
        observing = false
        suspend()
    }
    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        guard active else { return false }
        switch type {
        case .mouseMoved:
            return options.holdPointer && gestures.sliding
                && ProcessInfo.processInfo.systemUptime - lastFrame < 0.13
        case .scrollWheel:
            return windows.scroll(event, options)
        default:
            if type == .leftMouseDown || type == .rightMouseDown { gestures.click() }
            return options.dividers && windows.mouse(type, event.location)
        }
    }
    // Quartz provides elapsed time only. No key event tap, key codes or typed text.
    private static func keyIdleTime(frameAge: Double) -> Double {
        let down = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown)
        let up = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyUp)
        return min(down, up) - max(0, frameAge)
    }
    private func frame(_ count: Int32, _ id: Int32, _ x: Double, _ y: Double, _ time: Double) {
        guard active else { return }
        let now = ProcessInfo.processInfo.systemUptime
        // Drop a stalled main queue's old input instead of emitting a burst of media keys.
        if now - time > 0.25 {
            if count == 0 { gestures = Recognizer() } else { gestures.cancel() }
            return
        }
        lastFrame = now
        if count > 1 || (NSEvent.pressedMouseButtons != 0 && count > 0) {
            gestures.cancel()
            return
        }
        let point = count == 1 ? Contact(x, y, id: id) : nil
        let flags = NSEvent.modifierFlags
        let held = flags.contains(.option) || flags.contains(.function)
        guard
            let output = gestures.update(
                point, time: time, options: options, held: held,
                fine: flags.contains([.option, .shift]),
                secondsSinceKey: Self.keyIdleTime(frameAge: now - time))
        else { return }
        switch output {
        case .key(let code, let count, let fine):
            for _ in 0..<count { SystemControls.press(code, fine: fine) }
        case .action(let action): SystemControls.perform(action)
        case .seek(let seconds):
            guard now - lastSeek > 0.075 else { return }
            lastSeek = now
            SystemControls.seek(seconds)
        }
        if let strength = options.feedback(at: now, previous: lastTick) {
            lastTick = now
            strength.play()
        }
    }
}
