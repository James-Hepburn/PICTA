import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject private var progress: PuzzleProgress
    @ObservedObject private var gameCenter = GameCenter.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showHelp = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack (spacing: 12) {
                    ForEach (Achievement.all, content: row)

                    Button {
                        if !gameCenter.open () { showHelp = true }
                    } label: {
                        Label (gameCenter.isSignedIn ? "Open Game Center" : "Sign in to Game Center", systemImage: "gamecontroller.fill")
                    }
                    .buttonStyle (QuietButtonStyle ())
                    .padding (.top, 6)
                }
                .padding (18)
                .frame (maxWidth: 560)
                .frame (maxWidth: .infinity)
            }
            .romanNavigation ("Achievements")
            .toolbar {
                ToolbarItem (placement: .confirmationAction) { Button ("Done") { dismiss () } }
            }
            .alert ("Game Center is off", isPresented: $showHelp) {
                Button ("OK") {}
            } message: {
                Text ("You can sign in to Game Center in the Settings app. Your achievements are kept here either way.")
            }
        }
        .preferredColorScheme (.dark)
        .tint (Theme.gold)
    }

    private func row (_ achievement: Achievement) -> some View {
        let value = achievement.value (progress)
        let isEarned = value >= achievement.goal
        return HStack (spacing: 14) {
            Image (systemName: achievement.icon)
                .font (.title2)
                .foregroundStyle (isEarned ? Theme.umber : Theme.parchment.opacity (0.55))
                .frame (width: 50, height: 50)
                .background {
                    Circle ().fill (isEarned ? AnyShapeStyle (Theme.goldGradient) : AnyShapeStyle (Theme.board))
                }
            VStack (alignment: .leading, spacing: 4) {
                Text (achievement.title)
                    .font (.system (.headline, design: .serif))
                    .foregroundStyle (isEarned ? Theme.gold : Theme.parchment)
                Text (achievement.detail)
                    .font (.caption)
                    .foregroundStyle (Theme.parchment.opacity (0.8))
                    .fixedSize (horizontal: false, vertical: true)
                if !isEarned, achievement.goal > 1 {
                    HStack (spacing: 8) {
                        ProgressBar (value: Double (value) / Double (achievement.goal))
                        Text ("\(value)/\(achievement.goal)")
                            .font (.caption2.monospacedDigit ())
                            .foregroundStyle (Theme.parchment.opacity (0.8))
                    }
                }
            }
            .frame (maxWidth: .infinity, alignment: .leading)
            if isEarned {
                Image (systemName: "checkmark.seal.fill").foregroundStyle (Theme.gold)
            }
        }
        .padding (12)
        .panel ()
        .accessibilityElement (children: .ignore)
        .accessibilityLabel ("\(achievement.title). \(achievement.detail) \(isEarned ? "Earned" : "\(value) of \(achievement.goal)")")
    }
}
