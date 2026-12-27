import SwiftUI

struct HowToPlayView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack (alignment: .leading, spacing: 22) {
                    rule ("Read the clues", "Each number is a run of tiles in that color, in order. This row has 2 red, then 3 gold.",
                         clues: [("r", 2), ("u", 3)], cells: ["r", "r", nil, "u", "u", "u", nil])
                    rule ("Same color, leave a gap", "Two runs of one color always have at least one blank between them.",
                         clues: [("b", 2), ("b", 2)], cells: ["b", "b", nil, "b", "b", nil, nil])
                    rule ("New color, maybe no gap", "Runs of different colors can touch.",
                         clues: [("g", 3), ("w", 2)], cells: [nil, "g", "g", "g", "w", "w", nil])
                    text ("Paint", "Pick a color, then tap a cell or drag along a row or column.")
                    text ("Mark blanks", "Use the X tool on cells you know are empty.")
                    text ("Zoom", "On large levels, pinch to zoom in and drag with two fingers to look around, or use the magnifying glass. The clues stay in view.")
                    text ("Three lives", "A wrong move costs a life. Every level can be solved by logic, so you never have to guess. Turn on Relaxed mode in Settings to play without lives.")
                    text ("Three stars", "Each mistake or hint costs one star. You always keep at least one.")
                }
                .padding (20)
                .frame (maxWidth: 560)
                .frame (maxWidth: .infinity)
            }
            .romanNavigation ("How to play")
            .toolbar {
                ToolbarItem (placement: .confirmationAction) { Button ("Done") { dismiss () } }
            }
        }
        .preferredColorScheme (.dark)
        .tint (Theme.gold)
    }

    private func text (_ title: String, _ body: String) -> some View {
        VStack (alignment: .leading, spacing: 5) {
            Text (title)
                .font (.system (.headline, design: .serif))
                .foregroundStyle (Theme.gold)
            Text (body)
                .font (.subheadline)
                .foregroundStyle (Theme.parchment)
                .fixedSize (horizontal: false, vertical: true)
        }
    }

    private func rule (_ title: String, _ body: String, clues: [(Character, Int)], cells: [Character?]) -> some View {
        VStack (alignment: .leading, spacing: 10) {
            text (title, body)
            Canvas { context, size in
                let side = size.height
                for (i, clue) in clues.enumerated () {
                    let rect = CGRect (x: CGFloat (i) * side * 0.85, y: side * 0.1, width: side * 0.8, height: side * 0.8)
                    ClueChip.draw (ColorClue (color: clue.0, count: clue.1), letter: nil, in: rect, context: context)
                }
                for (i, cell) in cells.enumerated () {
                    let rect = CGRect (x: side * 1.9 + CGFloat (i) * side, y: 0, width: side, height: side)
                    context.fill (Path (rect), with: .color (i.isMultiple (of: 2) ? Theme.board : Theme.boardAlt))
                    if let cell { Tile.draw (Palette.color (cell), in: rect, context: context) }
                }
            }
            .frame (width: 32 * 8.9, height: 32)
            .accessibilityHidden (true)
        }
    }
}
