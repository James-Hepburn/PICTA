import SwiftUI

@main
struct PIСTAApp: App {
    @StateObject var gameData = GameData.shared
    @StateObject var progress = PuzzleProgress.shared
    @State private var showLoading = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView ()
                    .environmentObject (gameData)
                    .environmentObject (progress)
                    .preferredColorScheme (.dark)

                if showLoading {
                    LoadingView {
                        withAnimation {
                            showLoading = false
                        }
                    }
                    .transition (.opacity)
                }
            }
            .preferredColorScheme (.dark)
        }
    }
}
