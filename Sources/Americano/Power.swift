import Foundation
import IOKit.ps
import IOKit.pwr_mgt

/// Each assertion is owned by the process and released when its lifetime ends.
final class PowerHold {
    private var ids: [IOPMAssertionID] = []

    init(allowDisplaySleep: Bool, timeout: TimeInterval) throws {
        var types = [kIOPMAssertionTypePreventUserIdleSystemSleep]
        if !allowDisplaySleep { types.append(kIOPMAssertionTypePreventUserIdleDisplaySleep) }

        for type in types {
            var id = IOPMAssertionID()
            // The system timeout is a backstop if the main run loop is blocked.
            let result = IOPMAssertionCreateWithDescription(
                type as CFString, "Americano" as CFString, nil, nil, nil,
                timeout, timeout > 0 ? kIOPMAssertionTimeoutActionTurnOff as CFString : nil, &id
            )
            guard result == kIOReturnSuccess else {
                throw NSError(domain: NSMachErrorDomain, code: Int(result))
            }
            ids.append(id)
        }
    }

    deinit {
        for id in ids { IOPMAssertionRelease(id) }
    }
}

final class PowerSourceMonitor {
    private var source: CFRunLoopSource?
    private var usingBattery = isOnBattery()
    var onUnplug: (() -> Void)?

    init() {
        source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerSourceMonitor>.fromOpaque(context).takeUnretainedValue()
            let previously = monitor.usingBattery
            monitor.usingBattery = isOnBattery()
            if !previously && monitor.usingBattery { monitor.onUnplug?() }
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()

        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
    }

    deinit {
        if let source { CFRunLoopSourceInvalidate(source) }
    }
}

private func isOnBattery() -> Bool {
    guard let type = IOPSGetProvidingPowerSourceType(nil)?.takeUnretainedValue() else { return false }
    return type as String == kIOPMBatteryPowerKey
}
