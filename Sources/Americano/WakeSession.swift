import Foundation

/// Zero minutes means the user chose "Indefinitely".
struct WakeSession: Equatable {
    typealias Instant = ContinuousClock.Instant

    let minutes: Int
    private var deadline: Instant?
    private var pausedAt: Instant?

    init(minutes: Int, now: Instant) {
        self.minutes = minutes
        deadline = minutes == 0 ? nil : now.advanced(by: .seconds(minutes * 60))
    }

    var isPaused: Bool { pausedAt != nil }

    func remaining(at now: Instant) -> TimeInterval? {
        guard let deadline else { return nil }
        let parts = (pausedAt ?? now).duration(to: deadline).components
        return max(0, Double(parts.seconds) + Double(parts.attoseconds) / 1e18)
    }

    mutating func setPaused(_ pause: Bool, now: Instant) {
        guard pause != isPaused else { return }
        if let pausedAt {
            deadline = deadline?.advanced(by: pausedAt.duration(to: now))
        }
        pausedAt = pause ? now : nil
    }

    static func countdown(_ interval: TimeInterval) -> String {
        let seconds = Int(interval.rounded(.up))
        if seconds >= 3600 {
            return String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
        }
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

/// Keep the menu bar at five characters and wake the UI only when a digit changes.
struct MenuBarCountdown {
    let text: String
    let nextChange: TimeInterval

    init?(remaining: TimeInterval?) {
        guard let remaining, remaining > 0 else { return nil }
        let seconds = Int(remaining.rounded(.up))
        let unit = seconds >= 3600 ? 60 : 1
        let value = seconds / unit
        text = String(format: "%02d:%02d", value / 60, value % 60)
        nextChange = remaining - Double(value * unit - 1)
    }
}

final class WakeController {
    private(set) var session: WakeSession?
    private var hold: AnyObject?
    private var timer: Timer?
    var onChange: (() -> Void)?

    // Acquiring the replacement first keeps the previous session intact on error.
    private let acquire: (Bool, TimeInterval) throws -> AnyObject

    init(acquire: @escaping (Bool, TimeInterval) throws -> AnyObject = PowerHold.init) {
        self.acquire = acquire
    }

    func start(minutes: Int, paused: Bool, allowDisplaySleep: Bool,
               now: ContinuousClock.Instant = .now) throws {
        var next = WakeSession(minutes: minutes, now: now)
        next.setPaused(paused, now: now)
        try apply(next, allowDisplaySleep: allowDisplaySleep)
    }

    func refresh(paused: Bool, allowDisplaySleep: Bool) throws {
        guard var next = session else { return }
        next.setPaused(paused, now: .now)
        try apply(next, allowDisplaySleep: allowDisplaySleep)
    }

    private func apply(_ next: WakeSession, allowDisplaySleep: Bool) throws {
        let remaining = next.remaining(at: .now)
        if remaining == 0 { stop(); return }
        hold = next.isPaused ? nil : try acquire(allowDisplaySleep, remaining ?? 0)
        session = next
        scheduleExpiry()
        onChange?()
    }

    // Session expiry is independent of the countdown display.
    private func scheduleExpiry() {
        timer?.invalidate()
        timer = nil
        guard let session, !session.isPaused, let delay = session.remaining(at: .now) else { return }
        guard delay > 0 else { stop(); return }
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            self?.scheduleExpiry()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        hold = nil
        session = nil
        onChange?()
    }
}
