import ApplicationServices
import ServiceManagement
import SwiftUI

final class Preferences: ObservableObject {
    @Published var value: Options {
        didSet {
            guard !demo else { return }
            if let data = try? JSONEncoder().encode(value) {
                UserDefaults.standard.set(data, forKey: "options")
            }
            changed?()
        }
    }
    @Published var notice = ""
    @Published var needsAccess = false
    @Published var login = false
    @Published var loginError = ""
    @Published var tab = 0
    var changed: (() -> Void)?
    var resized: ((CGFloat) -> Void)?
    let demo: Bool
    init(demo: Bool) {
        self.demo = demo
        var options = demo ? Options() : Options.load(UserDefaults.standard.data(forKey: "options"))
        if !SystemControls.supportsSeek && options.bottom == .seek { options.bottom = .skip }
        value = options
    }
    func openAccess() {
        if needsAccess {
            let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
            _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
            if let url = URL(
                string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
            {
                NSWorkspace.shared.open(url)
            }
        } else {
            changed?()
        }
    }
    func refreshLogin() {
        if #available(macOS 13, *) { login = SMAppService.mainApp.status == .enabled }
    }
    @available(macOS 13, *)
    func setLogin(_ on: Bool) {
        loginError = ""
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            if SMAppService.mainApp.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            }
        } catch { loginError = error.localizedDescription }
        refreshLogin()
    }
}

private struct SettingsHeight: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

struct SettingsView: View {
    @ObservedObject var prefs: Preferences
    private let names = ["Top left", "Top right", "Bottom left", "Bottom right"]
    private let icons = ["arrow.up.left", "arrow.up.right", "arrow.down.left", "arrow.down.right"]
    @ViewBuilder private func rowTitle(_ title: String, systemImage: String) -> some View {
        if #available(macOS 12, *) {
            Label(title, systemImage: systemImage)
        } else {
            Text(title)
        }
    }
    @ViewBuilder private func hint(_ name: String, value: String) -> some View {
        if #available(macOS 13, *) {
            LabeledContent(name, value: value)
        } else {
            HStack {
                Text(name)
                Spacer()
                Text(value).foregroundColor(.secondary)
            }
        }
    }
    private func choice<T: RawRepresentable & Hashable & CaseIterable>(
        _ label: String, _ icon: String, _ selection: Binding<T>
    ) -> some View where T.RawValue == String {
        Picker(selection: selection) {
            ForEach(Array(T.allCases), id: \.self) { value in Text(value.rawValue).tag(value) }
        } label: {
            rowTitle(label, systemImage: icon)
        }
    }
    @ViewBuilder private var edges: some View {
        Section {
            choice("Left edge", "rectangle.lefthalf.inset.filled", $prefs.value.left)
            choice("Right edge", "rectangle.righthalf.inset.filled", $prefs.value.right)
            Picker(selection: $prefs.value.top) {
                Text("Keyboard light").tag(true)
                Text("Off").tag(false)
            } label: {
                rowTitle("Top edge", systemImage: "rectangle.tophalf.inset.filled")
            }
            Picker(selection: $prefs.value.bottom) {
                ForEach(Bottom.allCases.filter { $0 != .seek || SystemControls.supportsSeek }, id: \.self) {
                    Text($0.rawValue).tag($0)
                }
            } label: {
                rowTitle("Bottom edge", systemImage: "rectangle.bottomhalf.inset.filled")
            }
        } footer: {
            Text("Slide with one finger. Hold Shift and Option for smaller volume and brightness steps.")
        }
        Section {
            HStack {
                Text("Edge width")
                Spacer()
                Slider(value: $prefs.value.width, in: 0.04...0.18, step: 0.01) { Text("Edge width") }
                    .labelsHidden().frame(width: 152)
                Text("\(Int((prefs.value.width * 100).rounded()))%").font(.body.monospacedDigit())
                    .frame(width: 44, alignment: .trailing)
            }
            HStack {
                Text("Sensitivity")
                Spacer()
                Slider(value: $prefs.value.sensitivity, in: 0.5...3, step: 0.25) { Text("Sensitivity") }
                    .labelsHidden().frame(width: 152)
                Text(String(format: "%.3g×", locale: Locale.current, prefs.value.sensitivity))
                    .font(.body.monospacedDigit()).frame(width: 44, alignment: .trailing)
            }
        }
        if prefs.value.bottom != .off {
            Section {
                Toggle("Reverse media direction", isOn: $prefs.value.reversed)
                Toggle("Double-tap bottom edge to play or pause", isOn: $prefs.value.doublePlay)
            } footer: {
                if prefs.value.bottom == .seek {
                    Text("Slide to seek in five-second steps in supported players.")
                }
            }
        }
    }
    @ViewBuilder private var corners: some View {
        Section {
            ForEach(0..<4, id: \.self) { i in
                choice(names[i], icons[i], $prefs.value.corners[i])
            }
        } footer: {
            Text("Double-tap a corner with one finger. The edge width also sets the size of each corner.")
        }
    }
    @ViewBuilder private var windows: some View {
        Section {
            Toggle(isOn: $prefs.value.windows) {
                rowTitle("Tile windows", systemImage: "rectangle.split.2x1")
            }
            if prefs.value.windows {
                hint("Swipe up", value: "Fill the screen")
                hint("Swipe left or right", value: "Half")
                hint("Swipe diagonally", value: "Quarter")
                hint("Swipe down", value: "Restore or minimize")
            }
            Toggle("Resize adjacent windows together", isOn: $prefs.value.dividers)
        } footer: {
            Text("Swipe with two fingers over a title bar. Lift to place the window or slide back to cancel.")
        }
        Section {
            Toggle(isOn: $prefs.value.dock) { rowTitle("Dock gestures", systemImage: "dock.rectangle") }
            if prefs.value.dock {
                hint("Swipe up", value: "Show windows")
                hint("Swipe down", value: "Hide app")
                hint("Swipe left or right", value: "Cycle windows")
            }
        } footer: {
            Text("Swipe with two fingers over an app icon in the Dock.")
        }
    }
    @ViewBuilder private var general: some View {
        Section {
            if #available(macOS 13, *) {
                Toggle("Open at login", isOn: Binding(get: { prefs.login }, set: prefs.setLogin))
            } else {
                Text("To open at login, add Ledge in Users & Groups under Login Items.")
                    .font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if !prefs.loginError.isEmpty { Text(prefs.loginError).foregroundColor(.secondary) }
            Toggle("Hold pointer while sliding", isOn: $prefs.value.holdPointer)
        }
        Section {
            Toggle("Haptic feedback", isOn: $prefs.value.haptics)
            if prefs.value.haptics {
                HStack {
                    Text("Strength")
                    Spacer()
                    Picker("Strength", selection: $prefs.value.strength) {
                        ForEach(HapticStrength.allCases, id: \.self) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }.labelsHidden().pickerStyle(SegmentedPickerStyle()).fixedSize()
                    Button("Try") { prefs.value.strength.play() }
                        .accessibility(label: Text("Try haptic strength"))
                }
            }
        }
        Section {
            Picker("Start side gestures in", selection: $prefs.value.height) {
                Text("Entire edge").tag(1.0)
                Text("Bottom three quarters").tag(0.75)
                Text("Bottom half").tag(0.5)
                Text("Bottom quarter").tag(0.25)
            }
            Toggle("Require Fn or Option for edge gestures", isOn: $prefs.value.modifier)
            Toggle("Always use smaller steps", isOn: $prefs.value.precise)
        }
    }
    var contentHeight: CGFloat {
        let banner: CGFloat = prefs.notice.isEmpty && !prefs.value.paused ? 0 : 54
        switch prefs.tab {
        case 1: return 272 + banner
        case 2: return 550 + banner - (prefs.value.windows ? 0 : 152) - (prefs.value.dock ? 0 : 114)
        case 3: return (prefs.value.haptics ? 418 : 366) + (prefs.loginError.isEmpty ? 0 : 86) + banner
        default: return (prefs.value.bottom == .off ? 350 : prefs.value.bottom == .skip ? 448 : 480) + banner
        }
    }
    @ViewBuilder private var controls: some View {
        switch prefs.tab {
        case 0: edges
        case 1: corners
        case 2: windows
        default: general
        }
    }
    var body: some View {
        VStack(spacing: 0) {
            Picker("Settings", selection: $prefs.tab) {
                Text("Edges").tag(0)
                Text("Corners").tag(1)
                Text("Windows").tag(2)
                Text("General").tag(3)
            }.labelsHidden().pickerStyle(SegmentedPickerStyle()).fixedSize().padding(.top, 12).padding(
                .bottom, 4)
            if !prefs.notice.isEmpty || prefs.value.paused {
                HStack(spacing: 12) {
                    if #available(macOS 11, *) {
                        Image(systemName: prefs.needsAccess ? "hand.raised" : "pause.circle").font(.title2)
                    }
                    Text(prefs.notice.isEmpty ? "Gestures are paused." : prefs.notice)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if prefs.value.paused {
                        Button("Resume") { prefs.value.paused = false }
                    } else {
                        Button(prefs.needsAccess ? "Open Settings…" : "Retry") { prefs.openAccess() }
                    }
                }.padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 2)
            }
            if #available(macOS 13, *) {
                Form { controls }.formStyle(.grouped).toggleStyle(.switch).scrollContentBackground(.hidden)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) { controls }
                        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            if prefs.tab == 3 {
                Brand().frame(height: 38).padding(.bottom, 12)
            }
        }.frame(width: 466, height: contentHeight)
            .preference(key: SettingsHeight.self, value: contentHeight)
            .onPreferenceChange(SettingsHeight.self) { h in prefs.resized?(h) }
    }
}
