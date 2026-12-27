import SwiftUI

// MARK: - Clue
struct ColorClue: Equatable {
    let color: Character // key into Palette
    let count: Int
}

// MARK: - Cell State
/// The game rejects wrong moves at once, so a filled cell always holds its solution color.
enum CellState: Character {
    case empty = "."
    case filled = "#"
    case marked = "x" // known to be blank
}

struct GridPos: Hashable {
    let row: Int
    let col: Int
}

// MARK: - Nonogram Puzzle
struct NonogramPuzzle: Identifiable {
    let id: String
    let title: String
    let fact: String
    let packID: String
    let solution: [[Character?]] // nil = blank
    let rowClues: [[ColorClue]]
    let colClues: [[ColorClue]]
    let colors: [Character] // in palette order

    var gridSize: Int { solution.count }

    init (id: String, title: String, fact: String, packID: String, solution: [[Character?]]) {
        self.id = id
        self.title = title
        self.fact = fact
        self.packID = packID
        self.solution = solution
        rowClues = solution.map { Self.clues ($0) }
        colClues = solution.indices.map { col in Self.clues (solution.map { $0[col] }) }
        let used = Set (solution.flatMap { $0 }.compactMap { $0 })
        colors = Palette.order.filter (used.contains)
    }

    static func clues (_ line: [Character?]) -> [ColorClue] {
        var result: [ColorClue] = []
        var previous: Character?
        for cell in line {
            if let cell {
                if cell == previous, let last = result.popLast () {
                    result.append (ColorClue (color: cell, count: last.count + 1))
                } else {
                    result.append (ColorClue (color: cell, count: 1))
                }
            }
            previous = cell
        }
        return result
    }

    /// The same picture flipped left to right. Used by the daily puzzle.
    func mirrored (id: String) -> NonogramPuzzle {
        NonogramPuzzle (id: id, title: title, fact: fact, packID: "daily", solution: solution.map { $0.reversed () })
    }
}

// MARK: - Pack
struct NonogramPack: Identifiable {
    let id: String
    let title: String
    let icon: String // SF Symbol
    let accentColor: Color
    var productID: String? = nil // set for paid packs
    var puzzles: [NonogramPuzzle]
}
