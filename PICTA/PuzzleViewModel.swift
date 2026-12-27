import SwiftUI
import Combine

final class PuzzleViewModel: ObservableObject {
    enum Tool: Equatable {
        case paint (Character)
        case mark
    }

    static let maxLives = 3
    static let maxHints = 3

    let puzzle: NonogramPuzzle

    @Published private(set) var grid: [[CellState]]
    @Published private(set) var lives = maxLives
    @Published private(set) var mistakes = 0
    @Published private(set) var hintsUsed = 0
    @Published private(set) var elapsed = 0
    @Published private(set) var isSolved = false
    @Published private(set) var isGameOver = false
    @Published private(set) var newAchievements: [Achievement] = []
    @Published private(set) var wrongCell: GridPos?
    @Published private(set) var hintCell: GridPos?
    @Published private(set) var strokeCell: GridPos?
    @Published var tool: Tool

    private let progress: PuzzleProgress
    private let settings: UserDefaults
    private let sounds: SoundManager?

    // Current drag
    private var strokeStart: GridPos?
    private var strokeIsHorizontal: Bool?
    private var strokeStopped = false

    init (puzzle: NonogramPuzzle,
         progress: PuzzleProgress = .shared,
         settings: UserDefaults = .standard,
         sounds: SoundManager? = .shared) {
        self.puzzle = puzzle
        self.progress = progress
        self.settings = settings
        self.sounds = sounds
        grid = Self.blankGrid (puzzle.gridSize)
        tool = puzzle.colors.first.map (Tool.paint) ?? .mark
        restore ()
    }

    /// Cleaning up on the main actor, the compiler's default here, crashed in tests on iOS 26.3.
    nonisolated deinit {}

    var isPlaying: Bool { !isSolved && !isGameOver }
    var hintsLeft: Int { Self.maxHints - hintsUsed }
    var stars: Int { max (1, 3 - mistakes - hintsUsed) }
    var timeString: String { Self.format (elapsed) }

    static func format (_ seconds: Int) -> String {
        String (format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    // MARK: - Strokes
    /// Call with the cell under the finger, for taps and drags alike.
    /// A drag stays on one row or column, and stops at the first mistake.
    func stroke (to target: GridPos) {
        guard isPlaying, !strokeStopped else { return }
        guard let start = strokeStart, let last = strokeCell else {
            strokeStart = target
            strokeCell = target
            strokeStopped = !apply (at: target)
            return
        }
        if strokeIsHorizontal == nil, target != start {
            strokeIsHorizontal = abs (target.col - start.col) >= abs (target.row - start.row)
        }
        guard let horizontal = strokeIsHorizontal else { return }
        let end = horizontal ? GridPos (row: start.row, col: target.col) : GridPos (row: target.row, col: start.col)

        // Fast drags can skip cells, so walk through each one in between.
        var cell = last
        while cell != end, !strokeStopped, isPlaying {
            cell = GridPos (row: cell.row + (end.row - cell.row).signum (), col: cell.col + (end.col - cell.col).signum ())
            strokeCell = cell
            strokeStopped = !apply (at: cell)
        }
    }

    func endStroke () {
        guard strokeStart != nil else { return }
        strokeStart = nil
        strokeCell = nil
        strokeIsHorizontal = nil
        strokeStopped = false
        save ()
    }

    /// Returns false on a mistake. Settled cells are left alone.
    @discardableResult
    private func apply (at pos: GridPos) -> Bool {
        guard grid[pos.row][pos.col] == .empty else { return true }
        let answer = puzzle.solution[pos.row][pos.col]
        switch tool {
        case .paint (let color) where color == answer:
            fill (pos)
        case .mark where answer == nil:
            grid[pos.row][pos.col] = .marked
            hintCell = nil
        default:
            mistake (at: pos)
            return false
        }
        sounds?.playCorrect ()
        checkSolved ()
        return true
    }

    private func fill (_ pos: GridPos) {
        grid[pos.row][pos.col] = .filled
        hintCell = nil
        guard AppSettings.isOn (AppSettings.autoMark, in: settings) else { return }
        if isRowComplete (pos.row) {
            for col in grid.indices where grid[pos.row][col] == .empty { grid[pos.row][col] = .marked }
        }
        if isColComplete (pos.col) {
            for row in grid.indices where grid[row][pos.col] == .empty { grid[row][pos.col] = .marked }
        }
    }

    private func mistake (at pos: GridPos) {
        mistakes += 1
        wrongCell = pos
        Task { [weak self] in
            try? await Task.sleep (for: .milliseconds (450))
            if self?.wrongCell == pos { self?.wrongCell = nil }
        }
        if !AppSettings.isOn (AppSettings.relaxed, in: settings) {
            lives -= 1
            if lives <= 0 {
                isGameOver = true
                progress.clearSave (puzzle.id)
                sounds?.playGameOver ()
                return
            }
        }
        sounds?.playWrong ()
    }

    // MARK: - Hints
    /// Fills one cell the player could work out from the board as it stands.
    func useHint () {
        guard isPlaying, hintsLeft > 0 else { return }
        var solver = LineSolver (puzzle: puzzle, state: grid)
        var pick: GridPos?
        repeat {
            let learned = solver.pass ()
            pick = missingCells.first { solver.isKnown ($0.row, $0.col) }
            if !learned { break }
        } while pick == nil
        guard let pos = pick ?? missingCells.first else { return }

        hintsUsed += 1
        fill (pos)
        hintCell = pos
        sounds?.playCorrect ()
        checkSolved ()
        save ()
    }

    private var missingCells: [GridPos] {
        grid.indices.flatMap { row in
            grid.indices.compactMap { col in
                puzzle.solution[row][col] != nil && grid[row][col] != .filled ? GridPos (row: row, col: col) : nil
            }
        }
    }

    // MARK: - Completion
    func isRowComplete (_ row: Int) -> Bool {
        grid.indices.allSatisfy { puzzle.solution[row][$0] == nil || grid[row][$0] == .filled }
    }

    func isColComplete (_ col: Int) -> Bool {
        grid.indices.allSatisfy { puzzle.solution[$0][col] == nil || grid[$0][col] == .filled }
    }

    func remaining (_ color: Character) -> Int {
        missingCells.filter { puzzle.solution[$0.row][$0.col] == color }.count
    }

    private func checkSolved () {
        guard isPlaying, missingCells.isEmpty else { return }
        isSolved = true
        let before = Achievement.earned (progress)
        progress.recordWin (puzzle.id, stars: stars, time: elapsed)
        newAchievements = Achievement.all.filter { !before.contains ($0.id) && $0.isEarned (progress) }
        sounds?.playComplete ()
    }

    // MARK: - Clock
    func tick () {
        if isPlaying { elapsed += 1 }
    }

    // MARK: - Save and restore
    func save () {
        guard isPlaying, mistakes > 0 || grid.contains (where: { $0.contains { $0 != .empty } }) else { return }
        progress.save (SavedGame (
            cells: String (grid.flatMap { $0 }.map (\.rawValue)),
            lives: lives, mistakes: mistakes, hintsUsed: hintsUsed, elapsed: elapsed), for: puzzle.id)
    }

    private func restore () {
        guard let saved = progress.savedGame (puzzle.id) else { return }
        let n = puzzle.gridSize
        let cells = saved.cells.compactMap (CellState.init)
        // Drop the save if the level's art has changed since it was made.
        let fits = cells.count == n * n && cells.indices.allSatisfy { i in
            let answer = puzzle.solution[i / n][i % n]
            return cells[i] == .empty || (cells[i] == .filled) == (answer != nil)
        }
        guard fits, (1...Self.maxLives).contains (saved.lives) else {
            progress.clearSave (puzzle.id)
            return
        }
        grid = (0..<n).map { Array (cells[$0 * n ..< ($0 + 1) * n]) }
        lives = saved.lives
        mistakes = saved.mistakes
        hintsUsed = saved.hintsUsed
        elapsed = saved.elapsed
    }

    func restart () {
        progress.clearSave (puzzle.id)
        grid = Self.blankGrid (puzzle.gridSize)
        lives = Self.maxLives
        mistakes = 0
        hintsUsed = 0
        elapsed = 0
        isSolved = false
        isGameOver = false
        newAchievements = []
        wrongCell = nil
        hintCell = nil
        strokeStart = nil
        strokeCell = nil
        strokeIsHorizontal = nil
        strokeStopped = false
        tool = puzzle.colors.first.map (Tool.paint) ?? .mark
    }

    private static func blankGrid (_ n: Int) -> [[CellState]] {
        Array (repeating: Array (repeating: .empty, count: n), count: n)
    }
}
