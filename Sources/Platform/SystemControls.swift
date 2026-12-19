import AppKit
import ApplicationServices

extension HapticStrength {
    func play() {
        if playTrackpadPulse(waveform) != 0 {
            // Preserve feedback if a future OS stops exposing the actuator.
            let pattern: NSHapticFeedbackManager.FeedbackPattern
            switch self {
            case .light: pattern = .alignment
            case .medium: pattern = .generic
            case .strong: pattern = .levelChange
            }
            NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
        }
    }
}

enum SystemControls {
    private static let media = dlopen(
        "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY)
    static var supportsSeek: Bool {
        guard let media else { return false }
        return dlsym(media, "MRMediaRemoteSendCommand") != nil
            && dlsym(media, "kMRMediaRemoteOptionSkipInterval") != nil
    }
    static func seek(_ seconds: Int) {
        guard let media, let symbol = dlsym(media, "MRMediaRemoteSendCommand"),
            let option = dlsym(media, "kMRMediaRemoteOptionSkipInterval")
        else { return }
        typealias Send = @convention(c) (Int32, CFDictionary) -> Bool
        let send = unsafeBitCast(symbol, to: Send.self)
        let key = option.assumingMemoryBound(to: CFString.self).pointee
        _ = send(seconds > 0 ? 17 : 18, [key: abs(seconds)] as CFDictionary)
    }
    static func mediaEvent(_ code: Int, down: Bool, fine: Bool) -> CGEvent? {
        let state = down ? 0xa00 : 0xb00
        var flags = NSEvent.ModifierFlags(rawValue: UInt(state))
        if fine { flags.formUnion([.shift, .option]) }
        return NSEvent.otherEvent(
            with: .systemDefined, location: .zero, modifierFlags: flags,
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil, subtype: 8,
            data1: (code << 16) | state, data2: -1)?.cgEvent
    }
    static func press(_ code: Int, fine: Bool = false) {
        for down in [true, false] { mediaEvent(code, down: down, fine: fine)?.post(tap: .cghidEventTap) }
    }
    static func perform(_ action: Action) {
        switch action {
        case .mute: press(7)
        case .play: press(16)
        case .next: press(17)
        case .previous: press(18)
        case .mission, .desktop, .expose:
            let config = NSWorkspace.OpenConfiguration()
            config.createsNewApplicationInstance = true
            config.arguments = action == .desktop ? ["2"] : action == .expose ? ["1"] : []
            NSWorkspace.shared.openApplication(
                at: URL(fileURLWithPath: "/System/Applications/Mission Control.app"), configuration: config)
        case .spotlight:
            for down in [true, false] {
                let key = CGEvent(keyboardEventSource: nil, virtualKey: 49, keyDown: down)
                key?.flags = .maskCommand
                key?.post(tap: .cghidEventTap)
            }
        case .screenshot:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app"))
        case .center: Input.shared.windows.centerFocused()
        case .off: break
        }
    }
}
