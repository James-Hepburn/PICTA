import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var gameData: GameData
    @EnvironmentObject private var progress: PuzzleProgress
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false
    @State private var showHowTo = false
    @State private var showAchievements = false
    @EnvironmentObject private var store: Store
    @State private var today = Date ()

    private var daily: NonogramPuzzle { DailyPuzzle.puzzle (for: today, from: gameData.freePacks) }
    private var dailyDone: Bool { progress.dailyDays.contains (DailyPuzzle.key (for: today)) }
    private var myPacks: [NonogramPack] { gameData.packs.filter (store.isUnlocked) }
    private var solvedCount: Int { myPacks.reduce (0) { $0 + progress.completedCount (in: $1) } }
    private var levelCount: Int { myPacks.reduce (0) { $0 + $1.puzzles.count } }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack (spacing: 24) {
                        Spacer (minLength: 0)
                        title
                        hero (side: min (geo.size.height * 0.28, 280))
                        Spacer (minLength: 0)
                        buttons
                        stats
                    }
                    .padding (.horizontal, 28)
                    .padding (.vertical, 16)
                    .frame (maxWidth: 520, minHeight: geo.size.height)
                    .frame (maxWidth: .infinity)
                }
                .scrollBounceBehavior (.basedOnSize)
            }
            .background (FrescoBackground ())
            .toolbar {
                ToolbarItem (placement: .topBarLeading) {
                    Button ("How to play", systemImage: "questionmark.circle") { showHowTo = true }
                }
                ToolbarItem (placement: .topBarTrailing) {
                    Button ("Achievements", systemImage: "trophy") { showAchievements = true }
                }
                ToolbarItem (placement: .topBarTrailing) {
                    Button ("Settings", systemImage: "gearshape") { showSettings = true }
                }
            }
            .toolbarBackground (.hidden, for: .navigationBar)
        }
        .sheet (isPresented: $showSettings) { SettingsView () }
        .sheet (isPresented: $showHowTo) { HowToPlayView () }
        .sheet (isPresented: $showAchievements) { AchievementsView () }
        .onChange (of: scenePhase) { _, phase in
            if phase == .active { today = Date () } // the date may have changed overnight
        }
    }

    private var title: some View {
        VStack (spacing: 12) {
            Text ("PICTA")
                .font (.system (size: 76, weight: .black, design: .serif))
                .foregroundStyle (Theme.goldGradient)
                .shadow (color: Theme.umber.opacity (0.9), radius: 0, x: 2, y: 3)
                .accessibilityAddTraits (.isHeader)
            Meander ().frame (width: 230)
            Text ("Uncover the mosaics of ancient Rome")
                .font (.system (.subheadline, design: .serif))
                .italic ()
                .foregroundStyle (Theme.parchment.opacity (0.85))
        }
    }

    /// The last picture the player finished, or a helmet for new players.
    @ViewBuilder
    private func hero (side: CGFloat) -> some View {
        if let puzzle = gameData.puzzle (progress.lastCompleted) ?? gameData.puzzle ("legion_04") {
            MosaicView (puzzle: puzzle)
                .frame (width: side, height: side)
                .clipShape (RoundedRectangle (cornerRadius: 10))
                .padding (7)
                .overlay (RoundedRectangle (cornerRadius: 15).stroke (Theme.gold, lineWidth: 2))
                .shadow (color: .black.opacity (0.4), radius: 14, y: 6)
        }
    }

    private var buttons: some View {
        VStack (spacing: 12) {
            NavigationLink { PackSelectionView () } label: { Text (solvedCount == 0 ? "Begin" : "Play") }
                .buttonStyle (GoldButtonStyle ())
                .accessibilityIdentifier ("play")

            NavigationLink { PuzzleScreen (puzzles: [daily], index: 0) } label: {
                HStack (spacing: 8) {
                    Image (systemName: dailyDone ? "checkmark.seal.fill" : "calendar")
                    Text (dailyDone ? "Daily mosaic solved" : "Daily mosaic")
                    let streak = progress.streak (today: today)
                    if streak > 0 {
                        Label ("\(streak)", systemImage: "flame.fill")
                            .foregroundStyle (Theme.gold)
                            .accessibilityLabel ("\(streak) day streak")
                    }
                }
            }
            .buttonStyle (QuietButtonStyle ())
            .accessibilityIdentifier ("daily")
        }
    }

    private var stats: some View {
        HStack (spacing: 0) {
            stat ("\(solvedCount)/\(levelCount)", "Solved")
            stat ("\(progress.records.values.reduce(0) { $0 + $1.stars })", "Stars")
            stat ("\(progress.streak(today: today))", "Day streak")
        }
        .padding (.vertical, 14)
        .panel ()
    }

    private func stat (_ value: String, _ label: String) -> some View {
        VStack (spacing: 2) {
            Text (value)
                .font (.system (.title2, design: .serif, weight: .bold))
                .foregroundStyle (Theme.parchment)
            Text (label)
                .font (.caption)
                .foregroundStyle (Theme.parchment.opacity (0.75))
        }
        .frame (maxWidth: .infinity)
        .accessibilityElement (children: .combine)
    }
}

#Preview {
    ContentView ()
        .environmentObject (GameData.shared)
        .environmentObject (PuzzleProgress.shared)
        .environmentObject (Store.shared)
        .preferredColorScheme (.dark)
}
