import Foundation

/// The language picked in Settings. FlexCam's own text switches live;
/// AppleLanguages makes macOS menus and the camera prompt follow on the next launch.
@MainActor
final class LanguageSettings: ObservableObject {
    @Published var language: AppLanguage {
        didSet { persist() }
    }

    var strings: Strings { language.strings }

    init() {
        language = AppLanguage.stored
    }

    private func persist() {
        let defaults = UserDefaults.standard
        defaults.set(language.rawValue, forKey: AppLanguage.defaultsKey)
        switch language {
        case .system: defaults.removeObject(forKey: "AppleLanguages")
        case .english: defaults.set(["en"], forKey: "AppleLanguages")
        case .german: defaults.set(["de"], forKey: "AppleLanguages")
        }
    }
}
