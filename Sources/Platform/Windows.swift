import AppKit
import ApplicationServices

private func read<T>(_ e: AXUIElement, _ key: String) -> T? {
    var result: CFTypeRef?
    guard AXUIElementCopyAttributeValue(e, key as CFString, &result) == .success else { return nil }
    return result as? T
}
private func setAX(_ e: AXUIElement, _ key: String, _ value: CFTypeRef) {
    AXUIElementSetAttributeValue(e, key as CFString, value)
}
private func frameOf(_ e: AXUIElement) -> CGRect? {
    guard let p: AXValue = read(e, "AXPosition"), let s: AXValue = read(e, "AXSize") else { return nil }
    var origin = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(p, .cgPoint, &origin), AXValueGetValue(s, .cgSize, &size) else { return nil }
    return CGRect(origin: origin, size: size)
}
private func resize(_ e: AXUIElement, _ frame: CGRect) {
    var p = frame.origin
    var s = frame.size
    guard let size = AXValueCreate(.cgSize, &s), let pos = AXValueCreate(.cgPoint, &p) else { return }
    setAX(e, "AXSize", size)
    setAX(e, "AXPosition", pos)
    setAX(e, "AXSize", size)
}
private func flip(_ frame: CGRect) -> CGRect {
    var box = frame
    box.origin.y = (NSScreen.screens.first?.frame.height ?? 0) - frame.maxY
    return box
}
private func workArea(_ rect: CGRect) -> CGRect {
    func overlap(_ screen: NSScreen) -> CGFloat {
        let r = flip(screen.frame).intersection(rect)
        return r.isNull ? 0 : r.width * r.height
    }
    guard let screen = NSScreen.screens.max(by: { overlap($0) < overlap($1) }) else { return rect }
    return flip(screen.visibleFrame)
}
private struct Pair {
    let left, right: AXUIElement
    let a, b: CGRect
    func drag(_ x: CGFloat) {
        let split = min(max(x, a.minX + 200), b.maxX - 200)
        var l = a
        var r = b
        l.size.width = split - a.minX
        r.origin.x = split + b.minX - a.maxX
        r.size.width = b.maxX - r.minX
        resize(left, l)
        resize(right, r)
    }
}

final class Windows {
    private let system = AXUIElementCreateSystemWide()
    private var originals: [(AXUIElement, CGRect)] = []
    private var window: AXUIElement?
    private var dockURL: URL?
    private var area = CGRect.zero, before = CGRect.zero
    private var offset = CGPoint.zero
    private var destination: Placement?
    private var mouseDown: CGPoint?
    private var pair: Pair?
    private var lastResize = 0.0
    private var deadline: Timer?
    private var consumeMomentum = false
    private lazy var preview: NSPanel = {
        let panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
            defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        let v = NSView()
        v.wantsLayer = true
        v.layer?.cornerRadius = 14
        v.layer?.cornerCurve = .continuous
        v.layer?.borderWidth = 2
        panel.contentView = v
        return panel
    }()
    init() { AXUIElementSetMessagingTimeout(system, 0.045) }
    private func element(_ p: CGPoint) -> AXUIElement? {
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(p.x), Float(p.y), &hit) == .success else {
            return nil
        }
        return hit
    }
    private func parentWindow(_ e: AXUIElement) -> AXUIElement? {
        if (read(e, "AXRole") as String?) == "AXWindow" { return e }
        return read(e, "AXWindow")
    }
    private func canTile(_ win: AXUIElement) -> Bool {
        var writable = DarwinBoolean(false)
        return (read(win, "AXFullScreen") as Bool?) != true
            && AXUIElementIsAttributeSettable(win, "AXSize" as CFString, &writable) == .success
            && writable.boolValue
    }
    private func divider(_ location: CGPoint) -> Pair? {
        guard let l = element(CGPoint(x: location.x - 14, y: location.y)), let left = parentWindow(l),
            let a = frameOf(left), abs(a.maxX - location.x) <= 9,
            let r = element(CGPoint(x: location.x + 14, y: location.y)), let right = parentWindow(r),
            !CFEqual(left, right), let b = frameOf(right), abs(b.minX - location.x) <= 9,
            b.minX >= a.maxX - 2, a.width > 205, b.width > 205,
            canTile(left), canTile(right)
        else { return nil }
        return Pair(left: left, right: right, a: a, b: b)
    }
    func mouse(_ type: CGEventType, _ p: CGPoint) -> Bool {
        switch type {
        case .leftMouseDown:
            mouseDown = p
            pair = nil
        case .leftMouseDragged:
            if let start = mouseDown {
                mouseDown = nil
                if abs(p.x - start.x) >= abs(p.y - start.y) { pair = divider(start) }
            }
            if let pair {
                let now = ProcessInfo.processInfo.systemUptime
                if now - lastResize > 1 / 45 {
                    pair.drag(p.x)
                    lastResize = now
                }
                return true
            }
        case .leftMouseUp:
            pair?.drag(p.x)
            pair = nil
            mouseDown = nil
        default: break
        }
        return false
    }
    func centerFocused() {
        guard let app: AXUIElement = read(system, "AXFocusedApplication"),
            let w: AXUIElement = read(app, "AXFocusedWindow"), let f = frameOf(w), canTile(w)
        else { return }
        resize(w, Placement.center.frame(workArea(f), original: f))
    }
    private func begin(_ p: CGPoint, _ o: Options) {
        guard let e = element(p) else { return }
        if o.dock, (read(e, "AXSubrole") as String?) == "AXApplicationDockItem",
            let url: URL = read(e, "AXURL")
        {
            dockURL = url
            return
        }
        guard o.windows else { return }
        let role: String = read(e, "AXRole") ?? ""
        guard
            !["AXWebArea", "AXScrollArea", "AXOutline", "AXTable", "AXTextArea", "AXTextField"].contains(
                role),
            let win = parentWindow(e), let f = frameOf(win), f.contains(p),
            p.y - f.minY <= 39, canTile(win)
        else { return }
        window = win
        before = f
        area = workArea(f)
    }
    private func dockAction(_ url: URL, x: Double, y: Double) {
        let ws = NSWorkspace.shared
        let id = Bundle(url: url)?.bundleIdentifier
        let app = ws.runningApplications.first {
            $0.bundleURL == url || (id != nil && $0.bundleIdentifier == id)
        }
        if abs(y) > abs(x) && y < 0 {
            app?.hide()
            return
        }
        guard let app else {
            if y > abs(x) { ws.openApplication(at: url, configuration: .init()) }
            return
        }
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        let wins: [AXUIElement] = read(ax, "AXWindows") ?? []
        let normal = wins.filter { (read($0, "AXSubrole") as String?) == "AXStandardWindow" }
        app.unhide()
        app.activate(options: [])
        if abs(y) > abs(x) {
            for win in normal where (read(win, "AXMinimized") as Bool?) == true {
                setAX(win, "AXMinimized", kCFBooleanFalse)
            }
            if normal.count > 1 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    if app.isActive { SystemControls.perform(.expose) }
                }
            } else if normal.isEmpty {
                ws.openApplication(at: url, configuration: .init())
            }
        } else if let last = normal.last {
            let target = x < 0 || normal.count == 1 ? last : normal[1]
            setAX(target, "AXMinimized", kCFBooleanFalse)
            setAX(target, "AXMain", kCFBooleanTrue)
            AXUIElementPerformAction(target, "AXRaise" as CFString)
        }
    }
    private func saved(_ w: AXUIElement) -> Int? { originals.firstIndex { CFEqual($0.0, w) } }
    private func show(_ place: Placement?) {
        guard let place, let win = window else {
            preview.orderOut(nil)
            return
        }
        let rect: CGRect
        if place == .back {
            guard let i = saved(win) else {
                preview.orderOut(nil)
                return
            }
            rect = originals[i].1
        } else {
            rect = place.frame(area, original: before)
        }
        preview.contentView?.layer?.backgroundColor =
            NSColor.controlAccentColor.withAlphaComponent(0.13).cgColor
        preview.contentView?.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.7).cgColor
        preview.setFrame(flip(rect).insetBy(dx: 4, dy: 4), display: true)
        preview.orderFrontRegardless()
    }
    private func finish() {
        defer { resetScroll() }
        if let url = dockURL {
            if hypot(offset.x, offset.y) >= 36 {
                let delta = offset
                DispatchQueue.main.async { self.dockAction(url, x: delta.x, y: delta.y) }
            }
        } else if let w = window, let place = destination {
            if place == .back {
                if let index = saved(w) {
                    resize(w, originals.remove(at: index).1)
                } else {
                    setAX(w, "AXMinimized", kCFBooleanTrue)
                }
            } else {
                if saved(w) == nil {
                    if originals.count >= 32 { originals.removeFirst() }
                    originals.append((w, before))
                }
                resize(w, place.frame(area, original: before))
            }
        }
    }
    private func resetScroll() {
        deadline?.invalidate()
        deadline = nil
        if destination != nil { preview.orderOut(nil) }
        offset = .zero
        destination = nil
        window = nil
        dockURL = nil
    }
    func cancel() {
        resetScroll()
        pair = nil
        mouseDown = nil
        consumeMomentum = false
    }
    func scroll(_ cg: CGEvent, _ o: Options) -> Bool {
        guard o.windows || o.dock, let event = NSEvent(cgEvent: cg), event.hasPreciseScrollingDeltas else {
            return false
        }
        if !event.momentumPhase.isEmpty {
            defer { if event.momentumPhase.contains(.ended) { consumeMomentum = false } }
            return consumeMomentum
        }
        if event.phase.contains(.began) {
            resetScroll()
            begin(cg.location, o)
            consumeMomentum = window != nil || dockURL != nil
        }
        guard window != nil || dockURL != nil else { return false }
        if event.phase.contains(.cancelled) {
            resetScroll()
            return true
        }
        let multiplier: CGFloat = event.isDirectionInvertedFromDevice ? -1 : 1
        offset.x -= event.scrollingDeltaX * multiplier
        offset.y += event.scrollingDeltaY * multiplier
        if window != nil {
            let target = Placement.target(offset.x, offset.y)
            if target != destination {
                destination = target
                show(target)
            }
        }
        if event.phase.contains(.ended) {
            finish()
        } else {
            if let deadline {
                deadline.fireDate = Date(timeIntervalSinceNow: 1.2)
            } else {
                deadline = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
                    self?.resetScroll()
                }
            }
        }
        return true
    }
}
