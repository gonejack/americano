import AppKit
import ServiceManagement

private enum Pane: String, CaseIterable {
    case general, shortcuts, advanced

    var id: NSToolbarItem.Identifier { .init(rawValue) }

    var title: String {
        switch self {
        case .general: return localized("通用", "General")
        case .shortcuts: return localized("快捷键", "Shortcuts")
        case .advanced: return localized("高级", "Advanced")
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .shortcuts: return "command"
        case .advanced: return "gearshape.2"
        }
    }
}

final class SettingsWindow: NSWindowController, NSToolbarDelegate, NSWindowDelegate {
    var onChange: ((Preferences.Option) -> Void)?
    private let shortcut: GlobalShortcut
    private var recording: Any?
    private let recordButton = NSButton()
    private let resetButton = NSButton()
    private let shortcutHint = NSTextField(labelWithString: "")
    private let loginBox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private var currentPane = Pane.general
    private static let width: CGFloat = 372

    init(shortcut: GlobalShortcut) {
        self.shortcut = shortcut
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: Self.width, height: 162),
            styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false
        )
        super.init(window: window)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.tabbingMode = .disallowed
        window.toolbarStyle = .preference
        let toolbar = NSToolbar(identifier: "Settings")
        toolbar.delegate = self
        toolbar.displayMode = .iconAndLabel
        toolbar.allowsUserCustomization = false
        window.toolbar = toolbar
        display(.general)
        window.center()
    }

    required init?(coder: NSCoder) { fatalError("Use init(shortcut:)") }

    func present() {
        display(currentPane)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        Pane.allCases.map(\.id)
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarAllowedItemIdentifiers(toolbar)
    }

    func toolbarSelectableItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarAllowedItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        guard let pane = Pane(rawValue: id.rawValue) else { return nil }
        let item = NSToolbarItem(itemIdentifier: id)
        item.label = pane.title
        item.image = NSImage(systemSymbolName: pane.symbol, accessibilityDescription: pane.title)
        item.target = self
        item.action = #selector(selectPane)
        return item
    }

    @objc private func selectPane(_ item: NSToolbarItem) {
        if let pane = Pane(rawValue: item.itemIdentifier.rawValue) { display(pane) }
    }

    private func display(_ pane: Pane) {
        guard let window else { return }
        finishRecording()
        currentPane = pane
        window.title = pane.title
        window.toolbar?.selectedItemIdentifier = pane.id
        let height: CGFloat = pane == .advanced ? 224 : 162
        let content = NSView(frame: NSRect(x: 0, y: 0, width: Self.width, height: height))
        let stack: NSStackView
        switch pane {
        case .general: stack = generalView()
        case .shortcuts: stack = shortcutView()
        case .advanced: stack = advancedView()
        }
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
        ])

        var frame = window.frameRect(forContentRect: content.frame)
        frame.origin = NSPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
        window.contentView = content
        window.setFrame(frame, display: true, animate: window.isVisible && frame.height != window.frame.height)
    }

    private func column(_ items: [NSView], centered: Bool = false) -> NSStackView {
        let stack = NSStackView(views: items)
        stack.orientation = .vertical
        stack.alignment = centered ? .centerX : .leading
        stack.spacing = 9
        return stack
    }

    private func checkbox(_ option: Preferences.Option, _ text: String) -> NSButton {
        let box = NSButton(checkboxWithTitle: text, target: self, action: #selector(changeOption))
        box.identifier = NSUserInterfaceItemIdentifier(option.rawValue)
        box.state = Preferences[option] ? .on : .off
        return box
    }

    @objc private func changeOption(_ box: NSButton) {
        guard let key = box.identifier?.rawValue, let option = Preferences.Option(rawValue: key) else { return }
        Preferences[option] = box.state == .on
        onChange?(option)
    }

    private func generalView() -> NSStackView {
        loginBox.title = localized("登录时打开", "Launch at login")
        loginBox.target = self
        loginBox.action = #selector(changeLogin)
        updateLoginBox()
        let quick = checkbox(.toggleOnClick, localized("左键点击切换唤醒状态", "Activate on left-click"))
        quick.toolTip = localized("启用后，右键点击咖啡杯打开菜单。", "Right-click the cup to open the menu.")
        return column([
            loginBox,
            checkbox(.activateOnLaunch, localized("启动时自动保持唤醒", "Activate at launch")),
            quick,
        ])
    }

    private func updateLoginBox() {
        loginBox.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func changeLogin() {
        let service = SMAppService.mainApp
        defer { updateLoginBox() }
        do {
            if loginBox.state == .on {
                if service.status != .requiresApproval { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else {
                try service.unregister()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.informativeText += localized("\n请将应用移到“应用程序”文件夹后重试。", "\nMove the app to Applications and try again.")
            alert.runModal()
        }
    }

    func windowDidBecomeKey(_ notification: Notification) { updateLoginBox() }
    func windowDidResignKey(_ notification: Notification) { finishRecording() }

    private func advancedView() -> NSStackView {
        let duration = NSPopUpButton()
        for value in Preferences.durations {
            duration.addItem(withTitle: Preferences.durationTitle(value))
            duration.lastItem?.tag = value
        }
        duration.selectItem(withTag: Preferences.defaultMinutes)
        duration.target = self
        duration.action = #selector(changeDuration)
        let row = NSStackView(views: [
            NSTextField(labelWithString: localized("默认时长", "Default duration")), duration,
        ])
        let countdown = checkbox(.showCountdown, localized("显示倒计时", "Show countdown"))
        countdown.toolTip = localized("在咖啡杯旁显示剩余时间，不限时显示 ∞。", "Show the remaining time or ∞ for an indefinite session beside the cup.")
        let options = column([
            countdown,
            checkbox(.dimIcon, localized("未开启时淡化图标", "Dim icon while deactivated")),
            checkbox(.allowDisplaySleep, localized("允许显示器休眠", "Allow display to sleep")),
            checkbox(.pauseOnLock, localized("锁屏时暂停", "Pause while screen is locked")),
            checkbox(.stopOnBattery, localized("切换到电池供电时停止", "Deactivate when switching to battery")),
        ])
        let stack = column([row, options])
        stack.spacing = 16
        return stack
    }

    @objc private func changeDuration(_ popup: NSPopUpButton) {
        Preferences.defaultMinutes = popup.selectedTag()
    }

    private func shortcutView() -> NSStackView {
        let title = NSTextField(labelWithString: localized("开启或停止美式咖啡", "Activate or deactivate Americano"))
        recordButton.target = self
        recordButton.action = #selector(startRecording)
        recordButton.bezelStyle = .rounded
        if recordButton.constraints.isEmpty { recordButton.widthAnchor.constraint(equalToConstant: 152).isActive = true }
        resetButton.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: localized("清除", "Clear"))
        resetButton.isBordered = false
        resetButton.contentTintColor = .secondaryLabelColor
        resetButton.target = self
        resetButton.action = #selector(clearShortcut)
        resetButton.toolTip = localized("清除快捷键", "Clear shortcut")
        shortcutHint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        shortcutHint.textColor = .secondaryLabelColor
        updateShortcut()
        return column([title, NSStackView(views: [recordButton, resetButton]), shortcutHint], centered: true)
    }

    private func updateShortcut() {
        recordButton.title = Preferences.shortcut?.title ?? localized("录制快捷键", "Record Shortcut")
        resetButton.isHidden = Preferences.shortcut == nil
        shortcutHint.stringValue = localized("推荐使用 ⌃⌥A", "Recommended  ⌃⌥A")
    }

    @objc private func clearShortcut() {
        Preferences.shortcut = nil
        shortcut.register(nil)
        updateShortcut()
    }

    @objc private func startRecording() {
        if recording != nil { finishRecording(); return }
        shortcut.register(nil)
        recordButton.title = localized("请按下快捷键…", "Type shortcut…")
        resetButton.isHidden = true
        shortcutHint.stringValue = localized("按 Esc 取消", "Press Escape to cancel")
        recording = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.capture(event)
            return nil
        }
    }

    private func capture(_ event: NSEvent) {
        if event.keyCode == 53 { finishRecording(); return }
        guard let candidate = Shortcut(event: event) else {
            shortcutHint.stringValue = localized("请使用 ⌃、⌥ 或 ⌘ 加字母、数字或空格", "Use ⌃, ⌥ or ⌘ with a letter, number or space")
            return
        }
        guard shortcut.register(candidate) else {
            shortcutHint.stringValue = localized("此快捷键已被占用，请重试", "Shortcut unavailable. Try another.")
            return
        }
        Preferences.shortcut = candidate
        finishRecording(restore: false)
    }

    private func finishRecording(restore: Bool = true) {
        guard let recording else { return }
        NSEvent.removeMonitor(recording)
        self.recording = nil
        if restore { shortcut.register(Preferences.shortcut) }
        updateShortcut()
    }
}
