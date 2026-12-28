import AppKit
import Carbon.HIToolbox

struct Shortcut: Codable, Equatable {
    let keyCode: UInt32
    let modifiers: UInt32
    let title: String

    init?(event: NSEvent) {
        let flags = event.modifierFlags
        guard !flags.intersection([.command, .control, .option]).isEmpty,
              let key = event.charactersIgnoringModifiers?.uppercased(),
              key.count == 1, let character = key.first,
              character.isLetter || character.isNumber || key == " "
        else { return nil }

        var mask: UInt32 = 0
        var text = ""
        for (flag, bit, glyph) in [(NSEvent.ModifierFlags.control, controlKey, "⌃"),
                                   (.option, optionKey, "⌥"), (.shift, shiftKey, "⇧"),
                                   (.command, cmdKey, "⌘")] where flags.contains(flag) {
            mask |= UInt32(bit)
            text += glyph
        }

        keyCode = UInt32(event.keyCode)
        modifiers = mask
        title = text + (key == " " ? "Space" : key)
    }
}

/// Carbon delivers just the registered combination, without a global keyboard monitor.
final class GlobalShortcut {
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var localKeys: Any?
    var onPress: (() -> Void)?

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            let status = GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id
            )
            guard status == noErr, id.signature == 0x414D5243, id.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            let shortcut = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
            shortcut.onPress?()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    @discardableResult
    func register(_ shortcut: Shortcut?) -> Bool {
        if let localKeys {
            NSEvent.removeMonitor(localKeys)
            self.localKeys = nil
        }
        if let hotKey {
            UnregisterEventHotKey(hotKey)
            self.hotKey = nil
        }
        guard let shortcut else { return true }
        guard handler != nil else { return false }
        let id = EventHotKeyID(signature: 0x414D5243, id: 1)
        guard RegisterEventHotKey(
            shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(),
            OptionBits(kEventHotKeyExclusive), &hotKey
        ) == noErr else { return false }
        // Key equivalents delivered directly to a settings window can bypass Carbon.
        localKeys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard UInt32(event.keyCode) == shortcut.keyCode,
                  Shortcut(event: event)?.modifiers == shortcut.modifiers else { return event }
            if !event.isARepeat { self?.onPress?() }
            return nil
        }
        return true
    }

    deinit {
        register(nil)
        if let handler { RemoveEventHandler(handler) }
    }
}
