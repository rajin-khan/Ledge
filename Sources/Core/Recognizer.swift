import Foundation

enum Output: Equatable {
    case key(Int, Int, Bool)
    case action(Action)
    case seek(Int)
}

struct Contact {
    let id: Int32
    let x: Double
    let y: Double
    init(_ x: Double, _ y: Double, id: Int32 = 1) {
        self.x = x
        self.y = y
        self.id = id
    }
}

struct Slide {
    let start: Contact
    let time: Double
    var last: Contact
    var distance = 0.0
    var horizontal: Bool?
    var skipped = false
    var moved = false
}

struct Recognizer {
    private var slide: Slide?
    private var previousTime: Double?
    private var blocked = false
    private var tap: (zone: Zone, time: Double, start: Contact)?
    private static let typingDelay = 0.4
    var sliding: Bool { slide?.horizontal != nil }
    mutating func cancel() {
        blocked = true
        slide = nil
        tap = nil
    }

    mutating func click() {
        // A separate mouse click has no trackpad lift to clear a lockout.
        tap = nil
        if slide != nil { cancel() }
    }

    mutating func update(
        _ point: Contact?, time: Double, options o: Options,
        held: Bool = false, fine: Bool = false,
        secondsSinceKey: @autoclosure () -> Double = .infinity
    ) -> Output? {
        // Ignore a missing lift or a clock discontinuity. Never merge two separate touches.
        guard time.isFinite else {
            cancel()
            return nil
        }
        if let previousTime, time < previousTime || time - previousTime > 0.36 {
            tap = nil
            if slide != nil { cancel() }
        }
        previousTime = time
        // A rejected stroke cannot become a new one, even after a long pause.
        if blocked {
            if point == nil { blocked = false }
            return nil
        }
        if o.paused || (o.modifier && !held && point != nil) { cancel() }
        guard let p = point else {
            defer {
                slide = nil
                blocked = false
            }
            guard let s = slide else { return nil }
            guard !s.moved, (0.022..<0.23).contains(time - s.time),
                secondsSinceKey() >= Self.typingDelay
            else {
                tap = nil
                return nil
            }
            let x = s.start.x
            let y = s.start.y
            let corner = x < o.width ? (y > 0.5 ? 0 : 2) : x > 1 - o.width ? (y > 0.5 ? 1 : 3) : -1
            let zone: Zone
            let action: Action
            if corner >= 0 && (y < o.width || y > 1 - o.width) {
                guard let hit = Zone(rawValue: corner), o.corners.indices.contains(corner) else {
                    tap = nil
                    return nil
                }
                zone = hit
                action = o.corners[corner]
            } else if y < o.width && o.bottom != .off && o.doublePlay {
                zone = .middle
                action = .play
            } else {
                tap = nil
                return nil
            }
            guard action != .off else {
                tap = nil
                return nil
            }
            if let prev = tap, prev.zone == zone, time - prev.time < 0.36,
                s.time - prev.time >= 0.035,
                abs(x - prev.start.x) <= 0.065, abs(y - prev.start.y) <= 0.09
            {
                tap = nil
                return .action(action)
            }
            tap = (zone, time, s.start)
            return nil
        }
        guard !blocked else { return nil }
        guard (-0.05...1.05).contains(p.x), (-0.05...1.05).contains(p.y) else {
            cancel()
            return nil
        }
        let onEdge = (min(p.x, 1 - p.x) <= o.width && p.y <= o.height) || min(p.y, 1 - p.y) <= o.width
        guard slide != nil || onEdge, secondsSinceKey() >= Self.typingDelay else {
            cancel()
            return nil
        }
        guard var s = slide else {
            slide = Slide(start: p, time: time, last: p)
            return nil
        }
        guard p.id == s.start.id else {
            cancel()
            return nil
        }
        let dx = p.x - s.start.x
        let dy = p.y - s.start.y
        if max(abs(dx), abs(dy)) > 0.021 {
            s.moved = true
            tap = nil
        }
        if s.horizontal == nil {
            // Reject resting hands, diagonal brushes and abrupt contact jumps before holding the pointer.
            let travel = max(abs(dx), abs(dy))
            guard time - s.time <= 0.45, travel <= 0.18,
                travel < 0.035 || travel >= 1.7 * min(abs(dx), abs(dy))
            else {
                cancel()
                return nil
            }
            guard travel >= 0.035, time - s.time >= 0.028 else {
                slide = s
                return nil
            }
            let horizontal = abs(dx) > abs(dy)
            let origin = horizontal ? s.start.y : s.start.x
            if min(origin, 1 - origin) > o.width || (!horizontal && s.start.y > o.height)
                || (horizontal && (origin > 0.5 ? !o.top : o.bottom == .off))
                || (!horizontal && (origin > 0.5 ? o.right : o.left) == .off)
            {
                cancel()
                return nil
            }
            s.horizontal = horizontal
        }
        let h = s.horizontal == true
        let cross = h ? p.y : p.x
        guard abs(cross - (h ? s.start.y : s.start.x)) < max(0.085, o.width),
            min(cross, 1 - cross) < o.width + 0.055
        else {
            cancel()
            return nil
        }
        s.distance += h ? p.x - s.last.x : p.y - s.last.y
        s.last = p
        defer { slide = s }
        let sign = s.distance > 0 ? 1 : -1
        if h && s.start.y < 0.5 {
            let direction = sign * (o.reversed ? -1 : 1)
            if o.bottom == .skip {
                guard !s.skipped, abs(s.distance) >= 0.11 else { return nil }
                s.skipped = true
                return .action(direction > 0 ? .next : .previous)
            }
            guard abs(s.distance) >= 0.075 else { return nil }
            s.distance -= Double(sign) * 0.075
            return .seek(5 * direction)
        }
        guard (0.5...3).contains(o.sensitivity) else { return nil }
        let step = 1 / (16 * o.sensitivity)
        let count = min(3, Int(abs(s.distance) / step))
        guard count > 0 else { return nil }
        s.distance = s.distance.truncatingRemainder(dividingBy: step)
        let key = h ? 21 : (s.start.x > 0.5 ? o.right : o.left) == .sound ? 0 : 2
        return .key(key + (sign < 0 ? 1 : 0), count, !h && (fine || o.precise))
    }
}
