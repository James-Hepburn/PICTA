import SwiftUI
import Combine

// MARK: - Color Clue
struct ColorClue: Identifiable, Equatable {
    let id = UUID()
    let color: Color
    let colorName: String
    let count: Int
    
    static func == (lhs: ColorClue, rhs: ColorClue) -> Bool {
        lhs.colorName == rhs.colorName && lhs.count == rhs.count
    }
}

// MARK: - Cell State
enum CellState: Equatable {
    case empty
    case filled (colorName: String)
    case marked // X mark for "definitely empty"
}

// MARK: - Nonogram Puzzle
struct NonogramPuzzle: Identifiable {
    let id: String
    let title: String
    let packID: String
    let gridSize: Int
    let solution: [[String?]] // nil = empty, String = colorName
    let rowClues: [[ColorClue]]
    let colClues: [[ColorClue]]
    let previewColors: [Color] // dominant colors for thumbnail
    
    // Auto-generate clues from solution
    static func build (id: String, title: String, packID: String, solution: [[String?]], colorMap: [String: Color]) -> NonogramPuzzle {
        let size = solution.count
        var rowClues: [[ColorClue]] = []
        var colClues: [[ColorClue]] = []
        
        // Generate row clues
        for row in solution {
            rowClues.append (generateClues (line: row, colorMap: colorMap))
        }
        
        // Generate col clues
        for col in 0..<size {
            let column = (0..<size).map { solution [$0][col] }
            colClues.append (generateClues (line: column, colorMap: colorMap))
        }
        
        let allColors = Set (solution.flatMap { $0 }.compactMap { $0 })
        let previewColors = allColors.compactMap { colorMap [$0] }
        
        return NonogramPuzzle (
            id: id,
            title: title,
            packID: packID,
            gridSize: size,
            solution: solution,
            rowClues: rowClues,
            colClues: colClues,
            previewColors: previewColors
        )
    }
    
    private static func generateClues (line: [String?], colorMap: [String: Color]) -> [ColorClue] {
        var clues: [ColorClue] = []
        var i = 0
        while i < line.count {
            if let colorName = line [i] {
                var count = 1
                while i + count < line.count && line [i + count] == colorName {
                    count += 1
                }
                if let color = colorMap [colorName] {
                    clues.append (ColorClue (color: color, colorName: colorName, count: count))
                }
                i += count
            } else {
                i += 1
            }
        }
        return clues
    }
}

// MARK: - Pack / Theme
struct NonogramPack: Identifiable {
    let id: String
    let title: String
    let icon: String // SF Symbol
    let accentColor: Color
    let backgroundColors: [Color]
    var puzzles: [NonogramPuzzle]
    
    var completedCount: Int {
        puzzles.filter { PuzzleProgress.shared.isCompleted ($0.id) }.count
    }
    
    var isUnlocked: Bool {
        // First pack always unlocked, others unlock after completing previous
        return true // Simplified for now — can add unlock logic later
    }
    
    var progress: Double {
        guard !puzzles.isEmpty else { return 0 }
        return Double (completedCount) / Double (puzzles.count)
    }
}

// MARK: - Progress Tracker
class PuzzleProgress: ObservableObject {
    static let shared = PuzzleProgress ()
    
    @Published private(set) var completedPuzzles: Set <String> = []
    private let key = "completedPuzzles"
    
    init () {
        if let saved = UserDefaults.standard.array (forKey: key) as? [String] {
            completedPuzzles = Set (saved)
        }
    }
    
    func markCompleted (_ id: String) {
        completedPuzzles.insert (id)
        UserDefaults.standard.set (Array (completedPuzzles), forKey: key)
    }
    
    func isCompleted (_ id: String) -> Bool {
        completedPuzzles.contains (id)
    }
}
