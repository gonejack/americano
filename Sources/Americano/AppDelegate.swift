import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let wake = WakeController()
    private let powerSource = PowerSourceMonitor()
    private let shortcut = GlobalShortcut()
    private let menu = NSMenu()
    private let heading = NSMenuItem()
    private(set) lazy var statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var settings: SettingsWindow?
    private var countdown: Timer?
    private var currentIcon: CupIcon?
    private var menuIsOpen = false
    private var locked = false
    private var switchedOut = false
    private var shouldPause: Bool { Preferences[.pauseOnLock] && (locked || switchedOut) }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: [Preferences.Option.showCountdown.rawValue: true])
        applyAppearance()
        menu.autoenablesItems = false
        menu.delegate = self
        configureMenuBar()
        installAppMenu()
        observeSession()
        wake.onChange = { [weak self] in self?.updateStatus() }
        shortcut.onPress = { [weak self] in self?.toggle() }
        if !shortcut.register(Preferences.shortcut) {
            Preferences.shortcut = nil
            showError(localized("快捷键已被占用，请在设置中重新录制。", "Shortcut unavailable. Record another in Settings."))
        }
        powerSource.onUnplug = { [weak self] in
            if Preferences[.stopOnBattery] { self?.wake.stop() }
        }
        updateStatus()
        if Preferences[.activateOnLaunch] || CommandLine.arguments.contains("--start") {
            start(Preferences.defaultMinutes)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        wake.stop()
        DistributedNotificationCenter.default().removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openSettings() }
        return true
    }

    private func observeSession() {
        let distributed = DistributedNotificationCenter.default()
        distributed.addObserver(self, selector: #selector(screenLocked),
                                name: .init("com.apple.screenIsLocked"), object: nil)
        distributed.addObserver(self, selector: #selector(screenUnlocked),
                                name: .init("com.apple.screenIsUnlocked"), object: nil)
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(sessionChanged),
                              name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        workspace.addObserver(self, selector: #selector(sessionChanged),
                              name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        workspace.addObserver(self, selector: #selector(refreshSession),
                              name: NSWorkspace.didWakeNotification, object: nil)
    }

    @objc private func screenLocked() {
        locked = true
        if Preferences[.pauseOnLock] { refreshSession() }
    }

    @objc private func screenUnlocked() {
        locked = false
        if Preferences[.pauseOnLock] { refreshSession() }
    }

    @objc private func sessionChanged(_ notification: Notification) {
        switchedOut = notification.name == NSWorkspace.sessionDidResignActiveNotification
        if Preferences[.pauseOnLock] { refreshSession() }
    }

    @objc private func refreshSession() {
        do {
            try wake.refresh(paused: shouldPause, allowDisplaySleep: Preferences[.allowDisplaySleep])
        } catch {
            wake.stop()
            showError(error.localizedDescription)
        }
    }

    private func start(_ minutes: Int) {
        do {
            try wake.start(minutes: minutes, paused: shouldPause, allowDisplaySleep: Preferences[.allowDisplaySleep])
        } catch {
            showError(error.localizedDescription)
        }
    }

    private func toggle() {
        if wake.session == nil { start(Preferences.defaultMinutes) } else { wake.stop() }
    }

    private func showError(_ detail: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = localized("美式咖啡", "Americano")
        alert.informativeText = detail
        alert.runModal()
    }

    // MARK: - Status item

    private func configureMenuBar() {
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageOnly
        if Preferences[.toggleOnClick] {
            statusItem.menu = nil
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        } else {
            button.action = nil
            statusItem.menu = menu
        }
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .leftMouseUp, event?.modifierFlags.contains(.control) != true {
            toggle()
        } else {
            openMenu()
        }
    }

    @objc private func openMenu() {
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        if Preferences[.toggleOnClick] { statusItem.menu = nil }
    }

    private var statusText: String {
        guard let session = wake.session else { return localized("让这台 Mac 保持清醒", "Keep this Mac awake") }
        let state = session.isPaused ? localized("已暂停", "Paused") : localized("保持唤醒", "Keeping Mac awake")
        guard let remaining = session.remaining(at: .now) else {
            return state + " · " + Preferences.durationTitle(0)
        }
        return state + " · " + WakeSession.countdown(remaining)
    }

    private func updateStatus() {
        let active = wake.session?.isPaused == false
        let button = statusItem.button
        button?.appearsDisabled = !active && Preferences[.dimIcon]
        button?.setAccessibilityLabel(localized("美式咖啡", "Americano"))
        let label = localized("美式咖啡", "Americano")
        if let session = wake.session {
            let state = session.isPaused ? localized("已暂停", "Paused") : localized("保持唤醒", "Keeping Mac awake")
            button?.toolTip = label + " — " + state + " · " + Preferences.durationTitle(session.minutes)
        } else {
            button?.toolTip = label + " — " + statusText
        }
        if menuIsOpen && wake.session == nil { menu.cancelTracking() }
        updateCountdown()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        heading.title = statusText
        heading.isEnabled = false
        menu.addItem(heading)
        if wake.session != nil {
            menu.addItem(item(localized("停止唤醒", "Deactivate"), #selector(stop)))
            menu.addItem(.separator())
        }

        for minutes in Preferences.durations {
            let choice = item(Preferences.durationTitle(minutes), #selector(chooseDuration))
            choice.tag = minutes
            choice.state = wake.session?.minutes == minutes ? .on : .off
            menu.addItem(choice)
        }
        menu.addItem(.separator())
        menu.addItem(settingsItem())
        let more = NSMenuItem()
        more.title = localized("更多", "More")
        let submenu = NSMenu()
        submenu.addItem(item(localized("自定时长…", "Custom Duration…"), #selector(customDuration)))
        submenu.addItem(.separator())
        let appearance = NSMenuItem()
        appearance.title = localized("外观", "Appearance")
        let modes = NSMenu()
        for (index, title) in [localized("深色", "Dark"), localized("浅色", "Light"),
                               localized("跟随系统", "System")].enumerated() {
            let mode = item(title, #selector(changeAppearance))
            mode.tag = index
            mode.state = index == UserDefaults.standard.integer(forKey: "appearance") ? .on : .off
            modes.addItem(mode)
        }
        appearance.submenu = modes
        submenu.addItem(appearance)
        submenu.addItem(item(localized("关于美式咖啡", "About Americano"), #selector(about)))
        more.submenu = submenu
        menu.addItem(more)
        menu.addItem(.separator())
        menu.addItem(quitItem())
    }

    func menuWillOpen(_ menu: NSMenu) {
        menuIsOpen = true
        updateCountdown()
    }

    func menuDidClose(_ menu: NSMenu) {
        menuIsOpen = false
        updateCountdown()
    }

    @objc private func updateCountdown() {
        countdown?.invalidate()
        countdown = nil
        let remaining = wake.session?.remaining(at: .now)
        let display = MenuBarCountdown(remaining: remaining)
        let visible = Preferences[.showCountdown]
        let indefinite = wake.session?.minutes == 0
        let text = indefinite ? "∞" : display?.text ?? ""
        let icon = CupIcon(filled: wake.session?.isPaused == false, countdown: visible ? text : "")
        if icon != currentIcon, let button = statusItem.button {
            currentIcon = icon
            button.image = icon.makeImage()
            button.setAccessibilityValue(visible && indefinite ? Preferences.durationTitle(0) : icon.countdown)
        }
        if menuIsOpen { heading.title = statusText }

        guard let display, let remaining, wake.session?.isPaused == false, visible || menuIsOpen else { return }
        // The open menu always shows seconds, even when the status item shows hours.
        let delay = menuIsOpen ? remaining - remaining.rounded(.up) + 1 : display.nextChange
        let timer = Timer(timeInterval: delay, target: self, selector: #selector(updateCountdown),
                          userInfo: nil, repeats: false)
        RunLoop.main.add(timer, forMode: .common)
        countdown = timer
    }

    private func item(_ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: key)
        entry.target = self
        return entry
    }

    private func settingsItem() -> NSMenuItem {
        item(localized("设置…", "Preferences…"), #selector(openSettings), ",")
    }

    private func quitItem() -> NSMenuItem {
        item(localized("退出美式咖啡", "Quit Americano"), #selector(quit), "q")
    }

    // Key equivalents also work when a settings pane is the key window.
    private func installAppMenu() {
        let main = NSMenu()
        let app = NSMenu()
        app.addItem(item(localized("显示咖啡菜单", "Show Coffee Menu"), #selector(openMenu), "o"))
        app.addItem(settingsItem())
        app.addItem(quitItem())
        main.addItem(NSMenuItem())
        main.items[0].submenu = app

        let edit = NSMenu(title: localized("编辑", "Edit"))
        for (title, action, key) in [
            (localized("剪切", "Cut"), #selector(NSText.cut(_:)), "x"),
            (localized("复制", "Copy"), #selector(NSText.copy(_:)), "c"),
            (localized("粘贴", "Paste"), #selector(NSText.paste(_:)), "v"),
            (localized("全选", "Select All"), #selector(NSText.selectAll(_:)), "a"),
            (localized("关闭", "Close"), #selector(NSWindow.performClose(_:)), "w")
        ] {
            edit.addItem(withTitle: title, action: action, keyEquivalent: key)
        }
        main.addItem(NSMenuItem())
        main.items[1].submenu = edit
        NSApp.mainMenu = main
    }

    @objc private func chooseDuration(_ item: NSMenuItem) { start(item.tag) }
    @objc private func stop() { wake.stop() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func changeAppearance(_ sender: NSMenuItem) {
        UserDefaults.standard.set(sender.tag, forKey: "appearance")
        applyAppearance()
    }

    private func applyAppearance() {
        switch UserDefaults.standard.integer(forKey: "appearance") {
        case 0: NSApp.appearance = NSAppearance(named: .darkAqua)
        case 1: NSApp.appearance = NSAppearance(named: .aqua)
        default: NSApp.appearance = nil
        }
        menu.appearance = NSApp.appearance
    }

    @objc private func openSettings() {
        if settings == nil {
            settings = SettingsWindow(shortcut: shortcut)
            settings?.onChange = { [weak self] option in
                switch option {
                case .toggleOnClick: self?.configureMenuBar()
                case .showCountdown: self?.updateCountdown()
                case .dimIcon: self?.updateStatus()
                case .allowDisplaySleep, .pauseOnLock: self?.refreshSession()
                default: break
                }
            }
        }
        settings?.present()
    }

    @objc private func customDuration() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = localized("自定唤醒时长", "Custom Duration")
        alert.informativeText = localized("输入分钟数（1–1440）", "Enter the number of minutes (1–1440).")
        let field = NSTextField(string: "45")
        field.frame = NSRect(x: 0, y: 0, width: 200, height: 24)
        alert.accessoryView = field
        alert.addButton(withTitle: localized("开始", "Start"))
        alert.addButton(withTitle: localized("取消", "Cancel"))
        alert.window.initialFirstResponder = field
        while alert.runModal() == .alertFirstButtonReturn {
            if let value = Int(field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)),
               (1...1440).contains(value) {
                start(value)
                return
            }
            NSSound.beep()
            field.selectText(nil)
        }
    }

    @objc private func about() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = localized("美式咖啡", "Americano")
        if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            alert.messageText += " \(version)"
        }
        alert.informativeText = localized(
            "让 Mac 在空闲时保持唤醒。合上屏幕、手动选择睡眠或电量过低时，Mac 仍可进入睡眠。",
            "Keep your Mac awake while idle. Closing the lid, choosing Sleep or a critically low battery can still put it to sleep."
        )
        let repository = "https://github.com/gonejack/americano"
        let link = NSTextField(labelWithAttributedString: NSAttributedString(
            string: repository, attributes: [.link: repository]
        ))
        link.isSelectable = true
        link.allowsEditingTextAttributes = true
        link.sizeToFit()
        alert.accessoryView = link
        alert.runModal()
    }
}
