import SwiftUI

@main
struct PICTAApp: App {
    @StateObject private var gameData = GameData.shared
    @StateObject private var progress = PuzzleProgress.shared
    @StateObject private var store = Store.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var showLoading = !ProcessInfo.processInfo.arguments.contains ("-skipIntro")

    init () {
        AppSettings.registerDefaults ()
        Store.shared.start ()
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
            .environmentObject (store)
            .onChange (of: scenePhase, initial: true) { _, phase in
                if phase == .active { Task { await store.loadProducts () } }
            }
            .preferredColorScheme (.dark)
            .tint (Theme.gold)
        }
    }
}
