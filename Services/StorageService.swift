import Foundation

public struct AppSettings: Codable, Equatable {
    public var languageCode: String = ""
    public var hapticsEnabled: Bool = true
    public var scientificNotation: Bool = false
    public var onboardingDone: Bool = false
}

public enum StorageService {
    private static let settingsKey = "solvarra_settings_v1"

    private static var saveURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("solvarra_save.json")
    }

    public static func loadState() -> GameState? {
        guard let data = try? Data(contentsOf: saveURL) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: data)
    }

    public static func saveState(_ state: GameState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: saveURL, options: [.atomic])
        var url = saveURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
    }

    public static func loadSettings() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let s = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return s
    }

    public static func saveSettings(_ settings: AppSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }
}
