import Foundation

/// Works out what can be proved about a puzzle one line at a time, the way a player does.
/// Hints use it to pick a cell the player could have found. Tests use it to prove levels never need a guess.
struct LineSolver {
    typealias Options = UInt32 // bit 0 = blank, bit n = the puzzle's nth color

    let puzzle: NonogramPuzzle
    private(set) var grid: [[Options]]

    init (puzzle: NonogramPuzzle, state: [[CellState]]? = nil) {
        self.puzzle = puzzle
        let any: Options = (1 << UInt32 (puzzle.colors.count + 1)) - 1
        grid = puzzle.solution.indices.map { row in
            puzzle.solution.indices.map { col in
                switch state?[row][col] ?? .empty {
                case .empty: return any
                case .marked: return 1
                case .filled: return Self.bit (puzzle.solution[row][col], in: puzzle)
                }
            }
        }
    }

    static func bit (_ color: Character?, in puzzle: NonogramPuzzle) -> Options {
        guard let color, let index = puzzle.colors.firstIndex (of: color) else { return 1 }
        return 1 << UInt32 (index + 1)
    }

    func isKnown (_ row: Int, _ col: Int) -> Bool { grid[row][col].nonzeroBitCount == 1 }
    var isSolved: Bool { grid.allSatisfy { $0.allSatisfy { $0.nonzeroBitCount == 1 } } }

    /// One pass over every row and column. Returns true if it learned something.
    mutating func pass () -> Bool {
        let before = grid
        for row in grid.indices {
            if let line = narrow (grid[row], puzzle.rowClues[row]) { grid[row] = line }
        }
        for col in grid.indices {
            if let line = narrow (grid.map { $0[col] }, puzzle.colClues[col]) {
                for row in grid.indices { grid[row][col] = line[row] }
            }
        }
        return grid != before
    }

    /// Keeps only the options that appear in at least one valid arrangement of the clues.
    private func narrow (_ cells: [Options], _ clues: [ColorClue]) -> [Options]? {
        let n = cells.count, k = clues.count
        let bits = clues.map { Self.bit ($0.color, in: puzzle) }

        // Where the next clue may start if clue j is placed at i, or nil if it cannot go there.
        func next (_ i: Int, _ j: Int) -> Int? {
            let end = i + clues[j].count
            guard end <= n, (i..<end).allSatisfy ({ cells[$0] & bits[j] != 0 }) else { return nil }
            guard j + 1 < k, clues[j + 1].color == clues[j].color else { return end }
            return end < n && cells[end] & 1 != 0 ? end + 1 : nil
        }

        // fits[i][j]: cells from i on can hold clues from j on.
        var fits = Array (repeating: Array (repeating: false, count: k + 1), count: n + 1)
        fits[n][k] = true
        for i in stride (from: n - 1, through: 0, by: -1) {
            for j in 0...k {
                let blank = cells[i] & 1 != 0 && fits[i + 1][j]
                fits[i][j] = blank || (j < k && next (i, j).map { fits[$0][j + 1] } == true)
            }
        }
        guard fits[0][0] else { return nil }

        var result = Array (repeating: Options (0), count: n)
        var reached = Array (repeating: Array (repeating: false, count: k + 1), count: n + 1)
        reached[0][0] = true
        for i in 0..<n {
            for j in 0...k where reached[i][j] {
                if cells[i] & 1 != 0, fits[i + 1][j] {
                    result[i] |= 1
                    reached[i + 1][j] = true
                }
                if j < k, let after = next (i, j), fits[after][j + 1] {
                    let end = i + clues[j].count
                    for x in i..<end { result[x] |= bits[j] }
                    if after > end { result[end] |= 1 }
                    reached[after][j + 1] = true
                }
            }
        }
        return result
    }
}
