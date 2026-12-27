import Combine
import GameKit

/// Sends achievements to Game Center. It never interrupts: the sign-in sheet opens only when the player asks for it.
final class GameCenter: ObservableObject {
    static let shared = GameCenter ()

    @Published private(set) var isSignedIn = false
    private var signInSheet: UIViewController?
    private var reported: [String: Double] = [:]

    /// Cleaning up on the main actor, the compiler's default here, crashed in tests on iOS 26.3.
    nonisolated deinit {}

    func start () {
        GKLocalPlayer.local.authenticateHandler = { [weak self] sheet, _ in
            guard let self else { return }
            signInSheet = sheet
            isSignedIn = GKLocalPlayer.local.isAuthenticated
            if !isSignedIn { reported = [:] }
            report ()
        }
    }

    func report (_ progress: PuzzleProgress = .shared) {
        guard isSignedIn else { return }
        var changes: [String: Double] = [:]
        for achievement in Achievement.all {
            let percent = 100 * Double (achievement.value (progress)) / Double (achievement.goal)
            if percent > reported[achievement.gameCenterID] ?? 0 { changes[achievement.gameCenterID] = percent }
        }
        guard !changes.isEmpty else { return }
        let updates = changes.map { id, percent in
            let update = GKAchievement (identifier: id)
            update.percentComplete = percent
            update.showsCompletionBanner = false // the win screen already says so
            return update
        }
        Task {
            // After a failure these stay unreported, so the next win or launch sends them again.
            guard (try? await GKAchievement.report (updates)) != nil else { return }
            reported.merge (changes) { max ($0, $1) }
        }
    }

    /// Opens Game Center, or its sign-in sheet. Returns false if iOS offers neither.
    func open () -> Bool {
        if isSignedIn {
            GKAccessPoint.shared.trigger (state: .achievements) {}
            return true
        }
        guard let signInSheet, var top = UIApplication.shared.connectedScenes
            .compactMap ({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController }).first else { return false }
        while let next = top.presentedViewController { top = next }
        top.present (signInSheet, animated: true)
        return true
    }
}
