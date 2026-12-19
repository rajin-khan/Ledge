import CoreText
import SwiftUI

/// The wordmark uses live type so VoiceOver can read the app name and version together.
struct Brand: View {
    @Environment(\.colorScheme) private var scheme

    private static let lettering: Font = {
        if let url = Bundle.main.url(forResource: "LeckerliOne-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            if NSFont(name: "LeckerliOne-Regular", size: 24) != nil {
                return .custom("LeckerliOne-Regular", size: 24)
            }
        }
        return .system(size: 22, weight: .semibold, design: .rounded)
    }()
    private static let version =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    private static let light = trackpad(dark: false)
    private static let dark = trackpad(dark: true)

    private static func trackpad(dark: Bool) -> NSImage {
        guard #available(macOS 11, *),
            let url = Bundle.main.url(forResource: "Trackpad", withExtension: "svg"),
            let svg = try? String(contentsOf: url, encoding: .utf8)
        else { return MenuMark.active }
        let drawing = dark ? svg.replacingOccurrences(of: "#313341", with: "#F3F3FA") : svg
        return NSImage(data: Data(drawing.utf8)) ?? MenuMark.active
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(nsImage: scheme == .dark ? Self.dark : Self.light)
                .resizable().scaledToFit().frame(width: 33, height: 30)
                .rotationEffect(.degrees(-6)).accessibility(hidden: true)
            Text("Ledge").font(Self.lettering)
            if let version = Self.version {
                Text("v\(version)").font(.caption).foregroundColor(.secondary).padding(.leading, 2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
