import AppKit
import Testing
@testable import Americano

@Test func menuDurations() {
    #expect(Preferences.durations == [0, 10, 30, 60, 120, 240, 480, 720])
    #expect(WakeSession.countdown(0.1) == "0:01")
    #expect(WakeSession.countdown(60) == "1:00")
    #expect(WakeSession.countdown(43199.9) == "12:00:00")
}

@Test func compactCountdownChangesUnitsAtOneHour() {
    #expect(MenuBarCountdown(remaining: nil) == nil)
    #expect(MenuBarCountdown(remaining: 0) == nil)
    for (time, text) in [(0.01, "00:01"), (62.5, "01:03"), (3599, "59:59"),
                         (3600, "01:00"), (3660, "01:01"), (7199, "01:59"),
                         (43200, "12:00"), (86400, "24:00")] {
        #expect(MenuBarCountdown(remaining: time)?.text == text)
    }
    #expect(MenuBarCountdown(remaining: 3600)?.nextChange == 1)
    #expect(MenuBarCountdown(remaining: 7199)?.nextChange == 60)
    #expect(MenuBarCountdown(remaining: 9.25)?.nextChange == 0.25)
}

@MainActor @Test func cupAndCountdownShareACenterLine() throws {
    for scale in [1, 2] {
        for text in ["∞", "11:11", "09:59", "12:00"] {
            let icon = CupIcon(filled: true, countdown: text).makeImage()
            let bitmap = try #require(NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(icon.size.width) * scale,
                pixelsHigh: Int(icon.size.height) * scale, bitsPerSample: 8,
                samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            bitmap.size = icon.size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
            icon.draw(at: .zero, from: .zero, operation: .copy, fraction: 1)
            NSGraphicsContext.restoreGraphicsState()

            func center(of columns: Range<Int>) throws -> Double {
                let rows = (0..<bitmap.pixelsHigh).filter { y in
                    columns.contains { x in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.25 }
                }
                return Double(try #require(rows.first) + #require(rows.last)) / 2
            }

            let divider = 23 * scale
            let cup = try center(of: 0..<divider)
            let glyphs = try center(of: divider..<bitmap.pixelsWide)
            #expect(abs(glyphs - cup) <= 0.5, "\(text) at \(scale)×: cup \(cup), text \(glyphs)")
        }
    }
}

@Test func timedSessionPausesWithoutCountingLockTime() {
    let start = ContinuousClock.now
    var session = WakeSession(minutes: 10, now: start)
    #expect(session.remaining(at: start) == 600)
    session.setPaused(true, now: start + .seconds(90))
    session.setPaused(true, now: start + .seconds(130))
    #expect(session.remaining(at: start + .seconds(7200)) == 510)
    #expect(MenuBarCountdown(remaining: session.remaining(at: start + .seconds(7200)))?.text == "08:30")
    session.setPaused(false, now: start + .seconds(7200))
    #expect(session.remaining(at: start + .seconds(7709)) == 1)
    #expect(session.remaining(at: start + .seconds(7710)) == 0)
    #expect(session.remaining(at: start + .seconds(7711)) == 0)
}

@Test func indefiniteSessionDoesNotExpire() {
    let start = ContinuousClock.now
    var session = WakeSession(minutes: 0, now: start)
    session.setPaused(true, now: start)
    session.setPaused(false, now: start + .seconds(60))
    #expect(session.remaining(at: start + .seconds(86400)) == nil)
}

@MainActor @Test func pauseResumeAndStopReleasePowerHolds() throws {
    weak var current: NSObject?
    var displaySleep = false
    var timeout: TimeInterval = -1
    let controller = WakeController { allow, seconds in
        let token = NSObject()
        current = token
        timeout = seconds
        displaySleep = allow
        return token
    }
    try controller.start(minutes: 0, paused: false, allowDisplaySleep: false)
    #expect(timeout == 0 && !displaySleep)
    #expect(current != nil)
    try controller.refresh(paused: true, allowDisplaySleep: true)
    #expect(current == nil)
    try controller.refresh(paused: false, allowDisplaySleep: true)
    #expect(current != nil && displaySleep)
    try controller.start(minutes: 10, paused: false, allowDisplaySleep: false)
    #expect(timeout > 599 && timeout <= 600)
    #expect(!displaySleep)
    controller.stop()
    #expect(current == nil)
    #expect(controller.session == nil)
}

@MainActor @Test func failedReplacementPreservesPreviousSession() throws {
    struct PowerFailure: Error {}
    let controller = WakeController { _, seconds in
        if seconds > 0 { throw PowerFailure() }
        return NSObject()
    }
    try controller.start(minutes: 0, paused: false, allowDisplaySleep: false)
    #expect(throws: PowerFailure.self) {
        try controller.start(minutes: 10, paused: false, allowDisplaySleep: false)
    }
    #expect(controller.session?.minutes == 0)
    controller.stop()
}

@MainActor @Test func deadlineTimerEndsTheSessionAutomatically() async throws {
    weak var current: NSObject?
    let controller = WakeController { _, _ in
        let token = NSObject()
        current = token
        return token
    }
    try controller.start(minutes: 1, paused: false, allowDisplaySleep: false,
                         now: .now - .milliseconds(59800))
    #expect(current != nil)
    try await Task.sleep(for: .milliseconds(500))
    #expect(controller.session == nil)
    #expect(current == nil)
}

// Both tests hold real power assertions under the same process ID.
@Suite(.serialized) @MainActor struct AppIntegrationTests {
    @Test func statusItemUpdatesWithMenuClosed() async throws {
        _ = NSApplication.shared
        let delegate = AppDelegate()
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
        defer {
            delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
            NSStatusBar.system.removeStatusItem(delegate.statusItem)
        }

        let button = try #require(delegate.statusItem.button)
        let menu = try #require(delegate.statusItem.menu)
        delegate.menuNeedsUpdate(menu)
        let emptyWidth = try #require(button.image?.size.width)
        #expect(button.accessibilityValue() as? String == "")
        menu.performActionForItem(at: menu.indexOfItem(withTag: 120))
        #expect(button.accessibilityValue() as? String == "02:00")
        let timedWidth = try #require(button.image?.size.width)
        #expect(timedWidth > emptyWidth)
        menu.performActionForItem(at: menu.indexOfItem(withTag: 10))
        #expect(button.accessibilityValue() as? String == "10:00")
        try await Task.sleep(for: .milliseconds(1150))
        #expect(button.accessibilityValue() as? String == "09:59")
        #expect(button.image?.size.width == timedWidth)
        delegate.menuNeedsUpdate(menu)
        menu.performActionForItem(at: 3) // Indefinitely
        #expect(button.accessibilityValue() as? String == Preferences.durationTitle(0))
        let indefiniteWidth = try #require(button.image?.size.width)
        #expect(indefiniteWidth > emptyWidth && indefiniteWidth < timedWidth)
        #expect(button.imagePosition == .imageOnly)
        let showCountdown = Preferences[.showCountdown]
        defer { Preferences[.showCountdown] = showCountdown }
        Preferences[.showCountdown] = false
        delegate.menuWillOpen(menu)
        #expect(button.image?.size.width == emptyWidth)
        #expect(button.accessibilityValue() as? String == "")
        Preferences[.showCountdown] = true
        delegate.menuDidClose(menu)
        #expect(button.image?.size.width == indefiniteWidth)
        menu.performActionForItem(at: menu.indexOfItem(withTag: 30))
        #expect(button.accessibilityValue() as? String == "30:00")
        menu.performActionForItem(at: 1) // Deactivate
        #expect(button.accessibilityValue() as? String == "")
        #expect(button.image?.size.width == emptyWidth)
    }

    @Test func menuStartsReplacesAndStopsTheRealPowerAssertions() throws {
        _ = NSApplication.shared
        let delegate = AppDelegate()
        let menu = NSMenu()
        menu.autoenablesItems = false
        delegate.menuNeedsUpdate(menu)
        #expect(menu.items.dropFirst().prefix(8).map(\.tag) == Preferences.durations)
        #expect(!menu.items[0].isEnabled)

        func assertions() throws -> [String] {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
            process.arguments = ["-g", "assertions"]
            let pipe = Pipe()
            process.standardOutput = pipe
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return String(decoding: data, as: UTF8.self).components(separatedBy: .newlines)
                .filter { $0.contains("pid \(ProcessInfo.processInfo.processIdentifier)(") && $0.contains("named: \"Americano\"") }
        }

        menu.performActionForItem(at: 2)
        delegate.menuNeedsUpdate(menu)
        #expect(menu.item(withTag: 10)?.state == .on)
        let timed = try assertions()
        #expect(timed.contains { $0.contains("PreventUserIdleSystemSleep") })
        #expect(timed.contains { $0.contains("PreventUserIdleDisplaySleep") })

        menu.performActionForItem(at: 3)
        delegate.menuNeedsUpdate(menu)
        #expect(menu.items[3].state == .on)
        #expect(try assertions().count == 2)

        menu.performActionForItem(at: 1)
        delegate.menuNeedsUpdate(menu)
        #expect(try assertions().isEmpty)
        #expect(menu.items.allSatisfy { $0.state == .off })
    }
}
