import Foundation

/// Interface language is independent of the speech recognition language.
public enum InterfaceLanguage: String, CaseIterable, Identifiable {
    case system, english = "en", simplifiedChinese = "zh-Hans"

    public static let preferenceKey = "interfaceLanguage"
    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return L10n.text("Follow system")
        case .english: return "English"
        case .simplifiedChinese: return "简体中文"
        }
    }

    public func resolved(preferredLanguages: [String] = Locale.preferredLanguages) -> Self {
        guard self == .system else { return self }
        for identifier in preferredLanguages {
            let parts = identifier.lowercased().replacingOccurrences(of: "_", with: "-")
                .split(separator: "-")
            guard let language = parts.first else { continue }
            if language == "en" { return .english }
            if language == "zh" {
                if parts.contains("hans") { return .simplifiedChinese }
                if parts.contains("hant") || parts.contains("tw") || parts.contains("hk") || parts.contains("mo") {
                    continue
                }
                return .simplifiedChinese
            }
        }
        return .english
    }
}

/// The selected language is fixed for the lifetime of the app so that all
/// windows, alerts, and on-screen overlays change together on the next launch.
/// English source strings are also the fallback for missing translations.
public enum L10n {
    public static private(set) var preference: InterfaceLanguage = .system
    public static private(set) var current: InterfaceLanguage = .english

    /// Called once by the graphical app, before creating its state or views.
    /// Command-line tools and pure Core tests keep the English source strings.
    public static func configureForApp(defaults: UserDefaults = .standard,
                                       preferredLanguages: [String] = Locale.preferredLanguages) {
        preference = InterfaceLanguage(rawValue: defaults.string(forKey: InterfaceLanguage.preferenceKey) ?? "") ?? .system
        current = preference.resolved(preferredLanguages: preferredLanguages)
    }

    public static var locale: Locale {
        current == .simplifiedChinese ? Locale(identifier: "zh-Hans") : Locale(identifier: "en")
    }

    private static let chineseBundle: Bundle? = {
        // SwiftPM lowercases localization directories when it processes them
        // (`zh-hans.lproj`). Bundle lookups on macOS are case-sensitive, so
        // accept both spellings and keep working on case-sensitive volumes.
        for name in ["zh-Hans", "zh-hans"] {
            if let path = Bundle.module.path(forResource: name, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return bundle
            }
        }
        return nil
    }()

    public static func text(_ key: String, language: InterfaceLanguage = current) -> String {
        guard language.resolved() == .simplifiedChinese else { return key }
        return chineseBundle?.localizedString(forKey: key, value: key, table: nil) ?? key
    }

    /// Positional Foundation format specifiers let a translation reorder values.
    public static func format(_ key: String, language: InterfaceLanguage = current, _ arguments: String...) -> String {
        String(format: text(key, language: language), arguments: arguments.map { $0 as CVarArg })
    }
}
