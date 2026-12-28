import SwiftUI

struct LevelSelectionView: View {
    let pack: NonogramPack
    @EnvironmentObject private var progress: PuzzleProgress

    var body: some View {
        let completed = progress.completedCount (in: pack)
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

                LazyVGrid (columns: [GridItem (.adaptive (minimum: 102, maximum: 170), spacing: 12)], spacing: 12) {
                    ForEach (Array (pack.puzzles.enumerated ()), id: \.element.id) { index, puzzle in
                        NavigationLink { PuzzleScreen (puzzles: pack.puzzles, index: index) } label: {
                            LevelCell (puzzle: puzzle, number: index + 1,
                                      isCompleted: progress.isCompleted (puzzle.id),
                                      isStarted: progress.inProgress.contains (puzzle.id),
                                      stars: progress.records[puzzle.id]?.stars)
                        }
                        .buttonStyle (.plain)
                        .accessibilityIdentifier ("level_\(puzzle.id)")
                    }
                }
            }
            .padding (18)
        }
        .romanNavigation (pack.title)
    }
}

// MARK: - Level Cell
/// Solved levels show their mosaic. Unsolved ones keep the picture and its name secret.
struct LevelCell: View {
    let puzzle: NonogramPuzzle
    let number: Int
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
                        Text ("\(number)")
                            .font (.system (.title, design: .serif, weight: .bold))
                            .foregroundStyle (Theme.parchment)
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
        return "Level \(number), \(puzzle.gridSize) by \(puzzle.gridSize)\(isStarted ? ", in progress" : "")"
    }
}
