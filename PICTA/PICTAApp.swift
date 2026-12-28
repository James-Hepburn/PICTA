import SwiftUI

@main
struct PICTAApp: App {
    @StateObject private var gameData = GameData.shared
    @StateObject private var progress = PuzzleProgress.shared
    @State private var showLoading = !ProcessInfo.processInfo.arguments.contains ("-skipIntro")

    init () {
        AppSettings.registerDefaults ()
        // UI tests turn accounts off, so they never touch a real iCloud or Game Center account.
        guard !ProcessInfo.processInfo.arguments.contains ("-noAccounts"),
              ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        CloudSync.shared.onMerge = { GameCenter.shared.report () }
        CloudSync.shared.start ()
        PuzzleProgress.shared.onWin = {
            CloudSync.shared.sync ()
            GameCenter.shared.report ()
        }
        GameCenter.shared.start ()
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
