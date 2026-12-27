import SwiftUI

@main
struct PICTAApp: App {
    @StateObject private var gameData = GameData.shared
    @StateObject private var progress = PuzzleProgress.shared
    @State private var showLoading = !ProcessInfo.processInfo.arguments.contains ("-skipIntro")

    init () {
        AppSettings.registerDefaults ()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView ()

                if showLoading {
                    LoadingView {
                        withAnimation { showLoading = false }
                    }
                    .transition (.opacity)
                }
            }
            .environmentObject (gameData)
            .environmentObject (progress)
            .preferredColorScheme (.dark)
            .tint (Theme.gold)
        }
    }
}
