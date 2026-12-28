import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.sound) private var sound = true
    @AppStorage(AppSettings.haptics) private var haptics = true
    @AppStorage(AppSettings.relaxed) private var relaxed = false
    @AppStorage(AppSettings.autoMark) private var autoMark = true
    @AppStorage(AppSettings.colorLetters) private var colorLetters = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle ("Relaxed mode", isOn: $relaxed)
                    Toggle ("Mark finished lines", isOn: $autoMark)
                } header: {
                    Text ("Game")
                } footer: {
                    Text ("Relaxed mode has no lives, so you can't lose. Mistakes still cost stars. Finished lines get an X in every blank cell.")
                }
                Section {
                    Toggle ("Letters on colors", isOn: $colorLetters)
                } header: {
                    Text ("Accessibility")
                } footer: {
                    Text ("Adds a letter to each color in the clues, tiles and palette.")
                }
                Section ("Feedback") {
                    Toggle ("Sound", isOn: $sound)
                    Toggle ("Haptics", isOn: $haptics)
                }
                Section {
                    Link ("Privacy Policy", destination: URL (string: "https://james-hepburn.github.io/picta/privacy.html")!)
                    Link ("Support", destination: URL (string: "https://james-hepburn.github.io/picta/support.html")!)
                }
            }
            .navigationTitle ("Settings")
            .navigationBarTitleDisplayMode (.inline)
            .toolbar {
                ToolbarItem (placement: .confirmationAction) { Button ("Done") { dismiss () } }
            }
        }
        .preferredColorScheme (.dark)
        .tint (Theme.gold)
    }
}
