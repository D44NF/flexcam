import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var language: LanguageSettings
    @Environment(\.strings) private var s

    var body: some View {
        Form {
            Section(s.general) {
                Picker(s.language, selection: $language.language) {
                    ForEach(AppLanguage.allCases) { Text(s.languageName($0)).tag($0) }
                }
                Text(s.languageNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }
}
