import AppKit
import ApplicationServices
import Sparkle
import SwiftUI

#if SCREENSHOTS
    let previewPath = CommandLine.arguments.dropFirst().first.flatMap {
        $0 == "--preview" ? CommandLine.arguments.last : nil
    }

#else
    let previewPath: String? = nil
#endif
final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation, NSWindowDelegate {
    private var updates: SPUStandardUpdaterController!
    private var status: NSStatusItem!
    private var window: NSWindow?
    private let prefs = Preferences(demo: previewPath != nil)
    private var permissionTimer: Timer?
    private var sleeping = false
    private var wasReady: Bool?
    func applicationDidFinishLaunching(_ note: Notification) {
        #if SCREENSHOTS
            if let path = previewPath {
                preview(path)
                return
            }
        #endif
        guard let identifier = Bundle.main.bundleIdentifier else {
            NSApp.terminate(nil)
            return
        }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
        if let another = running.first(where: { $0.processIdentifier != getpid() }) {
            if let url = another.bundleURL {
                NSWorkspace.shared.openApplication(at: url, configuration: .init())
            }
            NSApp.terminate(nil)
            return
        }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        updates = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        prefs.automaticChecks = updates.updater.automaticallyChecksForUpdates
        prefs.updater = updates.updater
        prefs.changed = { [weak self] in self?.preferencesChanged() }
        Input.shared.failed = { [weak self] in self?.refresh() }
        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            nc.addObserver(self, selector: #selector(sleep), name: name, object: nil)
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            nc.addObserver(self, selector: #selector(wake), name: name, object: nil)
        }
        refresh()
        if !UserDefaults.standard.bool(forKey: "opened") || !prefs.notice.isEmpty {
            openSettings()
            UserDefaults.standard.set(true, forKey: "opened")
        }
    }
    @objc private func sleep() {
        sleeping = true
        Input.shared.suspend()
    }
    @objc private func wake() {
        sleeping = false
        Input.shared.wake()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { self.refresh() }
    }
    func applicationDidBecomeActive(_ notification: Notification) {
        if previewPath == nil && status != nil && !sleeping { refresh() }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if previewPath == nil { openSettings() }
        return true
    }
    private func preferencesChanged() {
        guard !sleeping else { return }
        if wasReady == true && !prefs.value.paused {
            if Input.shared.configure(prefs.value) == nil { return }
        }
        refresh()
    }
    private func refresh() {
        guard !sleeping else { return }
        let paused = prefs.value.paused
        let access = AXIsProcessTrusted()
        prefs.needsAccess = !access && !paused
        prefs.refreshLogin()
        if paused || !access {
            Input.shared.suspend()
            prefs.notice = paused ? "" : "Allow Ledge in Accessibility to send media keys and shortcuts."
        } else {
            prefs.notice = Input.shared.configure(prefs.value) ?? ""
        }
        let ready = !paused && prefs.notice.isEmpty
        if wasReady != ready {
            status.button?.image = ready ? MenuMark.active : MenuMark.paused
            wasReady = ready
        }
        status.button?.toolTip = ready ? "Ledge" : "Ledge is paused"
        updateTimer()
    }
    private func updateTimer() {
        if prefs.needsAccess && window?.isVisible == true {
            if permissionTimer == nil {
                permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.25, repeats: true) {
                    [weak self] _ in
                    if AXIsProcessTrusted() { self?.refresh() }
                }
                permissionTimer?.tolerance = 0.25
            }
        } else {
            permissionTimer?.invalidate()
            permissionTimer = nil
        }
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        menu.removeAllItems()
        if !prefs.notice.isEmpty {
            let message = prefs.needsAccess ? "Accessibility access needed" : "Gestures unavailable"
            menu.addItem(withTitle: message, action: nil, keyEquivalent: "")
            menu.addItem(.separator())
        }
        menu.addItem(
            withTitle: prefs.value.paused ? "Resume Gestures" : "Pause Gestures", action: #selector(toggle),
            keyEquivalent: ""
        ).target = self
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target =
            self
        menu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
            .target = self
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit Ledge", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        item.action != #selector(checkForUpdates) || updates.updater.canCheckForUpdates
    }
    @objc private func checkForUpdates() {
        NSApp.activate(ignoringOtherApps: true)
        updates.checkForUpdates(nil)
    }
    @objc private func toggle() { prefs.value.paused.toggle() }
    private func makeWindow() -> NSWindow {
        let host = NSHostingController(rootView: SettingsView(prefs: prefs))
        if #available(macOS 13, *) { host.sizingOptions = [] }
        let w = NSWindow(contentViewController: host)
        w.styleMask = [.titled, .closable]
        w.title = "Ledge"
        w.isReleasedWhenClosed = false
        w.delegate = self
        w.setContentSize(NSSize(width: 466, height: host.rootView.contentHeight))
        w.center()
        prefs.resized = { [weak w] height in
            DispatchQueue.main.async {
                guard let w else { return }
                var frame = w.frameRect(forContentRect: NSRect(x: 0, y: 0, width: 466, height: height))
                frame.origin = NSPoint(x: w.frame.minX, y: w.frame.maxY - frame.height)
                if previewPath == nil, let screen = w.screen {
                    frame.origin.y = max(frame.minY, screen.visibleFrame.minY)
                }
                w.setFrame(frame, display: true)
            }
        }
        return w
    }
    @objc private func openSettings() {
        refresh()
        if window == nil { window = makeWindow() }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        updateTimer()
    }
    func windowWillClose(_ notification: Notification) {
        permissionTimer?.invalidate()
        permissionTimer = nil
        window = nil
    }
    #if SCREENSHOTS
        private func preview(_ folder: String) {
            if CommandLine.arguments.contains("--light") { NSApp.appearance = NSAppearance(named: .aqua) }
            guard let down = SystemControls.mediaEvent(0, down: true, fine: false),
                let up = SystemControls.mediaEvent(0, down: false, fine: false),
                NSEvent(cgEvent: down)?.data1 == 0xa00, NSEvent(cgEvent: up)?.data1 == 0xb00
            else { fatalError("media keys") }
            print("Media key encoding passed. Seeking available: \(SystemControls.supportsSeek)")
            prefs.needsAccess = true
            prefs.notice = "Allow Ledge in Accessibility to send media keys and shortcuts."
            window = makeWindow()
            window?.setFrameOrigin(NSPoint(x: -9000, y: 340))
            window?.orderBack(nil)
            func capture(_ i: Int) {
                if i == 1 {
                    prefs.notice = ""
                    prefs.needsAccess = false
                }
                prefs.tab = max(0, i - 1)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    guard let w = self.window, let v = w.contentView?.superview else { exit(2) }
                    w.displayIfNeeded()
                    guard let b = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { exit(3) }
                    v.cacheDisplay(in: v.bounds, to: b)
                    let file = URL(fileURLWithPath: folder).appendingPathComponent("settings-\(i).png")
                    try! b.representation(using: .png, properties: [:])!.write(to: file)
                    if i < 3 { capture(i + 1) } else { exit(0) }
                }
            }
            capture(0)
        }
    #endif
}

let application = NSApplication.shared
let delegate = Delegate()
application.setActivationPolicy(.accessory)
application.delegate = delegate
application.run()
