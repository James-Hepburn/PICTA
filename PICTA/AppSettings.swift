import Foundation

/// Keys and defaults for the player's settings.
/// Views bind to these with @AppStorage. Everything else reads the static values.
enum AppSettings {
    static let sound = "settings.sound"
    static let haptics = "settings.haptics"
    static let relaxed = "settings.relaxed"
    static let autoMark = "settings.autoMark"
    static let colorLetters = "settings.colorLetters"
    static let seenHowTo = "settings.seenHowTo"

    static func registerDefaults (_ store: UserDefaults = .standard) {
        store.register (defaults: [
            sound: true,
            haptics: true,
            relaxed: false,
            autoMark: true,
            colorLetters: false,
        ])
    }

    static func isOn (_ key: String, in store: UserDefaults = .standard) -> Bool {
        store.bool (forKey: key)
    }
}
