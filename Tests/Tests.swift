import CoreGraphics
import Foundation

@main struct Tests {
    static func main() {
        var engine = Recognizer()
        var options = Options()
        var t = 0.0
        var checks = 0
        func check(_ value: Bool, _ message: String) {
            if !value { fatalError(message) }
            checks += 1
        }
        @discardableResult func touch(
            _ x: Double, _ y: Double, held: Bool = false, fine: Bool = false,
            after interval: Double = 0.05, keyAge: Double = .infinity
        ) -> Output? {
            t += interval
            return engine.update(
                Contact(x, y), time: t, options: options, held: held, fine: fine,
                secondsSinceKey: keyAge)
        }
        @discardableResult func lift(after interval: Double = 0.05, keyAge: Double = .infinity) -> Output? {
            t += interval
            return engine.update(nil, time: t, options: options, secondsSinceKey: keyAge)
        }
        touch(0.96, 0.3)
        check(touch(0.96, 0.34) == .key(0, 1, false), "volume up")
        check(engine.sliding, "hold cursor")
        check(touch(0.96, 0.265) == .key(1, 2, false), "volume reverse")
        lift()
        check(!engine.sliding, "release cursor")
        touch(0.03, 0.8)
        check(touch(0.03, 0.76, fine: true) == .key(3, 1, true), "fine brightness")
        lift()
        touch(0.55, 0.97)
        check(touch(0.6, 0.97) == .key(21, 1, false), "key light")
        lift()
        touch(0.2, 0.04)
        check(touch(0.3, 0.04) == .seek(5), "seek")
        lift()
        options.bottom = .skip
        touch(0.65, 0.04)
        check(touch(0.49, 0.04) == .action(.previous), "previous")
        check(touch(0.21, 0.04) == nil, "one skip per swipe")
        lift()
        touch(0.96, 0.97)
        check(lift() == nil, "single tap")
        touch(0.96, 0.97)
        check(lift() == .action(.mute), "double tap")
        touch(0.5, 0.5)
        touch(0.98, 0.5)
        check(touch(0.98, 0.6) == nil, "no entering from center")
        lift()
        touch(0.95, 0.5)
        engine.cancel()
        check(touch(0.95, 0.6) == nil, "multitouch lockout")
        lift()
        touch(0.95, 0.5)
        check(touch(0.948, 0.502) == nil && !engine.sliding, "jitter")
        lift()
        options.modifier = true
        touch(0.99, 0.51)
        check(touch(0.99, 0.56) == nil, "modifier required")
        lift()
        touch(0.99, 0.51, held: true)
        check(touch(0.99, 0.56, held: true) == .key(0, 1, false), "modifier accepted")
        lift()
        options.modifier = false
        options.height = 0.25
        touch(0.98, 0.5)
        check(touch(0.97, 0.62) == nil, "active area")
        lift()
        options.paused = true
        touch(0.98, 0.15)
        check(touch(0.98, 0.2) == nil, "paused")
        let screen = CGRect(x: -1400, y: 34, width: 1400, height: 900)
        check(Placement.target(3, 3) == nil, "cancel")
        check(Placement.target(-80, 3) == .left, "left")
        check(Placement.target(40, 55) == .topRight, "diagonal")
        check(Placement.target(0, -80) == .back, "restore")
        check(
            Placement.topRight.frame(screen, original: .zero)
                == CGRect(x: -700, y: 34, width: 700, height: 450), "upper right screen")
        check(
            Placement.bottomLeft.frame(screen, original: .zero)
                == CGRect(x: -1400, y: 484, width: 700, height: 450), "lower left screen")
        check(Placement.fill.frame(screen, original: .zero) == screen, "fill visible area")
        check(Placement.back.frame(screen, original: .zero) == .zero, "original size")
        options = Options()
        engine = Recognizer()
        options.left = .sound
        options.right = .off
        touch(0.05, 0.7)
        check(touch(0.05, 0.66) == .key(1, 1, false), "reassigned left edge")
        lift()
        touch(0.95, 0.1)
        check(touch(0.95, 0.2) == nil, "disabled right edge")
        lift()
        options.bottom = .skip
        options.reversed = true
        touch(0.4, 0.07)
        check(touch(0.53, 0.07) == .action(.previous), "reversed media")
        lift()
        options.doublePlay = true
        touch(0.5, 0.01)
        check(lift() == nil, "no playback on first tap")
        touch(0.5, 0.01)
        check(lift() == .action(.play), "deliberate double tap")
        touch(0.96, 0.95)
        lift()
        t += 0.5
        touch(0.96, 0.95)
        check(lift() == nil, "long pause between taps")
        t += 0.5
        touch(0.97, 0.97)
        check(touch(0.90, 0.97) == .key(22, 2, false), "slide out of corner")
        check(lift() == nil, "slide is never a tap")
        touch(0.06, 0.22)
        touch(0.06, 0.26)
        check(touch(0.3, 0.5) == nil && !engine.sliding, "return to center")
        lift()
        check(Placement.target(0, 70) == .fill, "upward swipe")
        check(Placement.target(100, 0) == .right, "rightward swipe")
        check(Placement.target(-80, -50) == .bottomLeft, "bottom left")
        check(
            Placement.center.frame(screen, original: CGRect(x: 0, y: 0, width: 400, height: 300)).origin
                == CGPoint(x: -900, y: 334), "center on left display")
        let data = try! JSONEncoder().encode(options)
        check((try? JSONDecoder().decode(Options.self, from: data)) == options, "preference round trip")
        var feedback = try! JSONDecoder().decode(Options.self, from: data)
        check(feedback.strength == .medium && feedback.haptics, "older settings default to medium")
        for level in HapticStrength.allCases {
            feedback.strength = level
            check(feedback.feedback(at: 1, previous: 0.9) == level, "selected strength")
            check(feedback.feedback(at: 1, previous: 0.98) == nil, "unchanged rate limit")
            let stored = try! JSONEncoder().encode(feedback)
            check((try? JSONDecoder().decode(Options.self, from: stored)) == feedback, "strength round trip")
        }
        check(HapticStrength.allCases.map { $0.waveform } == [3, 4, 6], "driver amplitudes")
        feedback.haptics = false
        check(feedback.feedback(at: 2, previous: 1) == nil, "feedback disabled")
        feedback.haptics = true
        check(feedback.feedback(at: 2, previous: 1) == .strong, "remember strength")
        feedback.paused = true
        check(feedback.feedback(at: 2, previous: 1) == nil, "paused")
        let odd = CGRect(x: -1521, y: 31, width: 1521, height: 937)
        let tl = Placement.topLeft.frame(odd, original: .zero)
        let tr = Placement.topRight.frame(odd, original: .zero)
        let bl = Placement.bottomLeft.frame(odd, original: .zero)
        let br = Placement.bottomRight.frame(odd, original: .zero)
        check(tl.maxX == tr.minX && bl.maxX == br.minX, "one vertical divider")
        check(tl.maxY == bl.minY && tr.maxY == br.minY, "one horizontal divider")
        check(tl.union(tr).union(bl).union(br) == odd, "odd display coverage")
        check(Options.load(nil) == Options(), "defaults")
        check(Options.load(Data("{}".utf8)) == Options(), "malformed preferences")
        var broken = Options()
        broken.corners = []
        check(Options.load(try? JSONEncoder().encode(broken)) == Options(), "invalid corner count")
        broken = Options()
        broken.height = -1
        check(Options.load(try? JSONEncoder().encode(broken)) == Options(), "invalid active region")
        check(Options.load(try? JSONEncoder().encode(feedback)) == feedback, "saved settings")
        options = Options()
        engine = Recognizer()
        touch(0.97, 0.5)
        t += 2
        check(touch(0.97, 0.8) == nil, "missing lift after a stall")
        lift()
        touch(0.98, 0.6)
        check(touch(.nan, 0.9) == nil && touch(0.98, 0.9) == nil, "malformed contact cancels gesture")
        lift()
        touch(0.98, 0.6)
        check(
            engine.update(Contact(0.98, 0.8, id: 2), time: t + 0.005, options: options) == nil,
            "changed contact identity")
        lift()
        touch(0.98, 0.96)
        lift()
        t -= 1
        touch(0.98, 0.96)
        check(lift() == nil, "clock resets cannot trigger double tap")
        engine = Recognizer()
        options = Options()
        // A palm that stays down cannot re-arm, even if the driver pauses for a stationary hand.
        for (x, y, dx, dy) in [
            (0.96, 0.4, 0.0, 0.06), (0.04, 0.4, 0.0, 0.06),
            (0.4, 0.97, 0.08, 0.0), (0.4, 0.02, 0.08, 0.0),
        ] {
            touch(x, y, keyAge: 0.399)
            check(touch(x + dx, y + dy, keyAge: 0.45) == nil && !engine.sliding, "typing guard")
            touch(x, y, after: 1)
            check(touch(x + dx, y + dy) == nil && !engine.sliding, "ignored until lift")
            lift()
            touch(x, y, keyAge: 0.401)
            check(touch(x + dx, y + dy) != nil, "fresh slide after typing")
            check(touch(x + 2 * dx, y + 2 * dy, keyAge: 0.01) == nil && !engine.sliding, "key during slide")
            lift()
        }
        touch(0.97, 0.95)
        lift()
        touch(0.97, 0.95)
        check(lift(keyAge: 0.01) == nil, "typing interrupts corner double tap on release")
        touch(0.97, 0.95, keyAge: 0.07)
        check(lift() == nil, "typing at touch down cancels tap")
        touch(0.97, 0.95)
        check(lift() == nil, "rejected tap cannot pair with later tap")
        engine.click()
        touch(0.97, 0.95)
        check(lift() == nil, "click clears first tap")
        touch(0.97, 0.95, after: 0.009)
        check(lift() == nil, "contact bounce between taps")
        touch(0.97, 0.95)
        check(lift(after: 0.008) == nil, "short noise spike")
        options.doublePlay = true
        touch(0.2, 0.05)
        lift()
        touch(0.76, 0.05)
        check(lift() == nil, "different parts of bottom edge")
        touch(0.77, 0.06)
        check(lift() == .action(.play), "nearby intentional taps")
        touch(0.97, 0.45)
        check(touch(0.92, 0.51) == nil && !engine.sliding, "diagonal brush")
        check(touch(0.97, 0.58) == nil, "diagonal stays rejected")
        lift()
        touch(0.04, 0.35)
        check(touch(0.04, 0.65) == nil && !engine.sliding, "abrupt jump")
        lift()
        touch(0.97, 0.45)
        touch(0.97, 0.45, after: 0.25)
        check(touch(0.97, 0.51, after: 0.25) == nil, "resting palm")
        lift()
        touch(0.97, 0.45)
        check(touch(0.97, 0.51, after: 0.008) == nil && !engine.sliding, "brief brush")
        lift()
        touch(0.97, 0.45)
        for frame in 1...3 {
            check(touch(0.97, 0.45 + Double(frame) * 0.012, after: 0.008) == nil, "wait for intent")
        }
        check(touch(0.97, 0.498, after: 0.008) == .key(0, 1, false), "continuous 125 Hz slide")
        engine.click()
        check(touch(0.97, 0.56) == nil && !engine.sliding, "click during slide")
        lift()
        engine.click()
        touch(0.97, 0.4)
        check(touch(0.97, 0.46) == .key(0, 1, false), "separate mouse click does not swallow next slide")
        lift()
        var queries = 0
        func keyAge() -> Double {
            queries += 1
            return 0.03
        }
        _ = engine.update(Contact(0.5, 0.5), time: t + 0.01, options: options, secondsSinceKey: keyAge())
        lift()
        check(queries == 0, "center touches never query keyboard timing")
        for i in 1...100 {
            _ = engine.update(
                Contact(0.99, 0.4), time: t + Double(i) * 0.01,
                options: options, secondsSinceKey: keyAge())
        }
        check(queries == 1, "ignored stroke stops querying keyboard timing")
        print("\(checks) checks passed.")
    }
}
