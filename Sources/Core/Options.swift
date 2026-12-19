import Foundation

enum Action: String, Codable, CaseIterable {
    case off = "None"
    case mute = "Mute"
    case play = "Play or pause"
    case next = "Next track"
    case previous = "Previous track"
    case mission = "Mission Control"
    case desktop = "Show desktop"
    case expose = "App windows"
    case spotlight = "Spotlight"
    case screenshot = "Screenshot tools"

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let name = try container.decode(String.self)
        // Retire only this shortcut without resetting the other three or the user's settings.
        if name == "Center window" {
            self = .off
        } else if let action = Action(rawValue: name) {
            self = action
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown corner shortcut")
        }
    }
}
enum Bottom: String, Codable, CaseIterable {
    case off = "Off"
    case skip = "Skip tracks"
    case seek = "Seek"
}
enum Side: String, Codable, CaseIterable {
    case light = "Brightness"
    case sound = "Volume"
    case off = "Off"
}
enum Zone: Int, CaseIterable { case topLeft, topRight, bottomLeft, bottomRight, middle }
enum HapticStrength: String, Codable, CaseIterable {
    case light = "Light"
    case medium = "Medium"
    case strong = "Strong"
    // The base amplitudes for these three trackpad actuations increase in this order.
    var waveform: Int32 {
        switch self {
        case .light: return 3
        case .medium: return 4
        case .strong: return 6
        }
    }
}

struct Options: Codable, Equatable {
    var left = Side.light, right = Side.sound, top = true, bottom = Bottom.seek
    var sensitivity = 2.0, width = 0.12, height = 1.0
    var reversed = false, doublePlay = false, holdPointer = true, haptics = true, modifier = false,
        precise = false
    // Older settings files have only the haptics switch.
    private var savedStrength: HapticStrength?
    var strength: HapticStrength {
        get { savedStrength ?? .medium }
        set { savedStrength = newValue }
    }
    func feedback(at time: Double, previous: Double) -> HapticStrength? {
        guard haptics, !paused, time - previous > 0.045 else { return nil }
        return strength
    }
    var corners: [Action] = [.off, .mute, .off, .off]
    var paused = false

    static func load(_ data: Data?) -> Options {
        guard let data, let saved = try? JSONDecoder().decode(Self.self, from: data),
            saved.corners.count == 4, (0.5...3).contains(saved.sensitivity),
            (0.04...0.18).contains(saved.width), [0.25, 0.5, 0.75, 1.0].contains(saved.height)
        else { return Options() }
        return saved
    }
}
