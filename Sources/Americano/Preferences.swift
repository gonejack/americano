import Foundation

func localized(_ chinese: String, _ english: String) -> String {
    Bundle.main.preferredLocalizations.first == "zh-Hans" ? chinese : english
}

enum Preferences {
    enum Option: String {
        case activateOnLaunch, toggleOnClick, showCountdown, dimIcon, allowDisplaySleep, pauseOnLock, stopOnBattery
    }

    static subscript(option: Option) -> Bool {
        get { UserDefaults.standard.bool(forKey: option.rawValue) }
        set { UserDefaults.standard.set(newValue, forKey: option.rawValue) }
    }

    static let durations = [0, 10, 30, 60, 120, 240, 480, 720]

    static var defaultMinutes: Int {
        get {
            let minutes = UserDefaults.standard.integer(forKey: "defaultMinutes")
            return durations.contains(minutes) ? minutes : 0
        }
        set { UserDefaults.standard.set(newValue, forKey: "defaultMinutes") }
    }

    static var shortcut: Shortcut? {
        get {
            guard let data = UserDefaults.standard.data(forKey: "shortcut") else { return nil }
            return try? JSONDecoder().decode(Shortcut.self, from: data)
        }
        set {
            UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "shortcut")
        }
    }

    static func durationTitle(_ minutes: Int) -> String {
        if minutes == 0 { return localized("不限时", "Indefinitely") }
        if minutes % 60 != 0 {
            return localized("\(minutes) 分钟", minutes == 1 ? "1 Minute" : "\(minutes) Minutes")
        }
        let hours = minutes / 60
        return localized("\(hours) 小时", hours == 1 ? "1 Hour" : "\(hours) Hours")
    }
}
