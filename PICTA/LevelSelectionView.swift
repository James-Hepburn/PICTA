import StoreKit
import SwiftUI

struct LevelSelectionView: View {
    let pack: NonogramPack
    @EnvironmentObject private var progress: PuzzleProgress
    @EnvironmentObject private var store: Store

    var body: some View {
        let completed = progress.completedCount (in: pack)
        let playable = store.playable (pack)
        ScrollView {
            VStack (spacing: 18) {
                HStack (spacing: 14) {
                    Image (systemName: pack.icon)
                        .font (.title2.bold ())
                        .foregroundStyle (pack.accentColor)
                    ProgressBar (value: Double (completed) / Double (max (pack.puzzles.count, 1)))
                    Text ("\(completed)/\(pack.puzzles.count)")
                        .font (.subheadline.bold ().monospacedDigit ())
                        .foregroundStyle (Theme.gold)
                }
                .padding (16)
                .panel ()

                if !store.isUnlocked (pack) { UnlockPanel (pack: pack) }

                LazyVGrid (columns: [GridItem (.adaptive (minimum: 102, maximum: 170), spacing: 12)], spacing: 12) {
                    ForEach (Array (pack.puzzles.enumerated ()), id: \.element.id) { index, puzzle in
                        NavigationLink { PuzzleScreen (puzzles: playable, index: index) } label: {
                            LevelCell (puzzle: puzzle, number: index + 1,
                                      isLocked: index >= playable.count,
                                      isCompleted: progress.isCompleted (puzzle.id),
                                      isStarted: progress.inProgress.contains (puzzle.id),
                                      stars: progress.records[puzzle.id]?.stars)
                        }
                        .buttonStyle (.plain)
                        .disabled (index >= playable.count)
                        .accessibilityIdentifier ("level_\(puzzle.id)")
                    }
                }
            }
            .padding (18)
        }
        .romanNavigation (pack.title)
        .storeMessage ()
    }
}

// MARK: - Unlock Panel
struct UnlockPanel: View {
    let pack: NonogramPack
    @EnvironmentObject private var store: Store

    var body: some View {
        VStack (spacing: 12) {
            Text ("Level 1 is free to try. Unlock all \(pack.puzzles.count) levels with one payment. They're yours for good, on all your devices.")
                .font (.subheadline)
                .foregroundStyle (Theme.parchment)
                .multilineTextAlignment (.center)
                .fixedSize (horizontal: false, vertical: true)
            if let product = store.product (for: pack) {
                Button { Task { await store.buy (product) } } label: {
                    if store.isBusy { ProgressView ().tint (Theme.umber) } else { Text ("Unlock for \(product.displayPrice)") }
                }
                .buttonStyle (GoldButtonStyle ())
                .accessibilityIdentifier ("unlock")
            }
            Button ("Restore purchases") { Task { await store.restore () } }
                .font (.footnote.weight (.semibold))
                .foregroundStyle (Theme.gold)
        }
        .disabled (store.isBusy)
        .padding (16)
        .panel ()
    }
}

extension View {
    /// Shows what the App Store had to say, if anything.
    func storeMessage () -> some View { modifier (StoreMessage ()) }
}

private struct StoreMessage: ViewModifier {
    @EnvironmentObject private var store: Store

    func body (content: Content) -> some View {
        content.alert ("App Store", isPresented: Binding { store.message != nil } set: { if !$0 { store.message = nil } }) {
            Button ("OK") {}
        } message: {
            Text (store.message ?? "")
        }
    }
}

// MARK: - Level Cell
/// Solved levels show their mosaic. Unsolved ones keep the picture and its name secret.
struct LevelCell: View {
    let puzzle: NonogramPuzzle
    let number: Int
    let isLocked: Bool
    let isCompleted: Bool
    let isStarted: Bool
    let stars: Int?

    var body: some View {
        VStack (spacing: 7) {
            Group {
                if isCompleted {
                    MosaicView (puzzle: puzzle)
                } else {
                    ZStack {
                        Theme.board
                        if isLocked {
                            Image (systemName: "lock.fill")
                                .font (.title3)
                                .foregroundStyle (Theme.parchment.opacity (0.45))
                        } else {
                            Text ("\(number)")
                                .font (.system (.title, design: .serif, weight: .bold))
                                .foregroundStyle (Theme.parchment)
                        }
                    }
                    .aspectRatio (1, contentMode: .fit)
                }
            }
            .clipShape (RoundedRectangle (cornerRadius: 8))
            .overlay (alignment: .bottomTrailing) {
                if isStarted {
                    Image (systemName: "pause.circle.fill")
                        .foregroundStyle (Theme.umber, Theme.gold)
                        .padding (5)
                }
            }

            Text (isCompleted ? puzzle.title : "\(puzzle.gridSize)×\(puzzle.gridSize)")
                .font (.system (.caption, design: .serif, weight: .semibold))
                .foregroundStyle (isCompleted ? Theme.gold : Theme.parchment.opacity (0.8))
                .lineLimit (1)
                .minimumScaleFactor (0.65)
            StarRow (stars: stars ?? 0)
        }
        .padding (9)
        .panel ()
        .contentShape (Rectangle ())
        .accessibilityElement (children: .ignore)
        .accessibilityLabel (label)
    }

    private var label: String {
        if isCompleted { return "Level \(number), \(puzzle.title), solved, \(stars ?? 0) of 3 stars" }
        return "Level \(number), \(puzzle.gridSize) by \(puzzle.gridSize)\(isLocked ? ", locked" : isStarted ? ", in progress" : "")"
    }
}
