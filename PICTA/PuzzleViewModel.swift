import SwiftUI
import Combine

class PuzzleViewModel: ObservableObject {
    let puzzle: NonogramPuzzle
    
    @Published var grid: [[CellState]]
    @Published var selectedColor: String = ""
    @Published var isErasing: Bool = false
    @Published var isMarking: Bool = false // X marks
    @Published var isSolved: Bool = false
    @Published var showCelebration: Bool = false
    @Published var mistakeCount: Int = 0
    @Published var elapsedSeconds: Int = 0
    @Published var livesRemaining: Int = 3
    @Published var isGameOver:     Bool = false
    
    private var timer: AnyCancellable?
    private var startTime: Date = Date ()
    
    let availableColors: [(String, Color)]
    
    init (puzzle: NonogramPuzzle) {
        self.puzzle = puzzle
        self.grid = Array (repeating: Array (repeating: .empty, count: puzzle.gridSize), count: puzzle.gridSize)
        
        // Extract unique colors from solution
        let colorNames = Set (puzzle.solution.flatMap { $0 }.compactMap { $0 })
        self.availableColors = colorNames.compactMap { name in
            guard let color = PictaColors.map [name] else { return nil }
            return (name, color)
        }.sorted { $0.0 < $1.0 }
        
        self.selectedColor = availableColors.first?.0 ?? ""
        startTimer ()
    }
    
    // MARK: - Cell Interaction
    func tapCell (row: Int, col: Int) {
        guard !isSolved && !isGameOver else { return }
        
        if isMarking {
            switch grid [row][col] {
            case .marked:
                grid [row][col] = .empty
            case .empty:
                grid [row][col] = .marked
                if puzzle.solution [row][col] != nil {
                    // X on a cell that should be filled — wrong
                    DispatchQueue.main.asyncAfter (deadline: .now () + 0.15) {
                        self.grid [row][col] = .empty
                    }
                    SoundManager.shared.playWrong ()
                    deductLife ()
                } else {
                    // X on a cell that should be empty — correct
                    SoundManager.shared.playCorrect ()
                }
            default:
                break
            }
            return
        }
        
        if isErasing {
            grid [row][col] = .empty
            return
        }
        
        guard !selectedColor.isEmpty else { return }
        
        switch grid [row][col] {
        case .filled (let colorName) where colorName == selectedColor:
            grid [row][col] = .empty
        default:
            grid [row][col] = .filled (colorName: selectedColor)
            let expected = puzzle.solution [row][col]
            if expected != selectedColor {
                // Wrong color or filled a blank cell
                DispatchQueue.main.asyncAfter (deadline: .now () + 0.15) {
                    self.grid [row][col] = .empty
                }
                SoundManager.shared.playWrong ()
                deductLife ()
            } else {
                SoundManager.shared.playCorrect ()
                checkSolution ()
            }
        }
    }

    private func deductLife () {
        mistakeCount += 1
        livesRemaining -= 1
        if livesRemaining <= 0 {
            SoundManager.shared.playGameOver ()
            stopTimer ()
            DispatchQueue.main.asyncAfter (deadline: .now () + 0.2) {
                self.isGameOver = true
            }
        }
    }
    
    // MARK: - Validation
    func checkSolution () {
        for row in 0..<puzzle.gridSize {
            for col in 0..<puzzle.gridSize {
                let expected = puzzle.solution [row][col]
                let current = grid [row][col]
                
                switch (expected, current) {
                case (nil, .filled):
                    return // Not solved yet — wrong cell filled
                case (let e?, .filled (let c)) where e != c:
                    return // Wrong color
                case (let e?, .empty):
                    let _ = e
                    return // Missing fill
                default:
                    continue
                }
            }
        }
        
        // All cells match!
        solvePuzzle ()
    }
    
    private func solvePuzzle () {
        stopTimer ()
        isSolved = true
        SoundManager.shared.playComplete ()
        PuzzleProgress.shared.markCompleted (puzzle.id)
        
        DispatchQueue.main.asyncAfter (deadline: .now () + 0.3) {
            self.showCelebration = true
        }
    }
    
    // MARK: - Timer
    private func startTimer () {
        startTime = Date ()
        timer = Timer.publish (every: 1, on: .main, in: .common)
            .autoconnect ()
            .sink { [weak self] _ in
                guard let self else { return }
                self.elapsedSeconds = Int (Date ().timeIntervalSince (self.startTime))
            }
    }
    
    func stopTimer () {
        timer?.cancel ()
    }
    
    var timeString: String {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return String (format: "%02d:%02d", minutes, seconds)
    }
    
    // MARK: - Row/Col Validation State
    func isRowComplete (_ row: Int) -> Bool {
        let rowClues = puzzle.rowClues [row]
        if rowClues.isEmpty {
            return grid [row].allSatisfy { $0 == .empty }
        }
        
        // Build run-length encoding of current row
        var currentRuns: [(String, Int)] = []
        var i = 0
        while i < puzzle.gridSize {
            if case .filled (let color) = grid [row][i] {
                var count = 1
                while i + count < puzzle.gridSize,
                      case .filled (let c2) = grid [row][i + count], c2 == color {
                    count += 1
                }
                currentRuns.append ((color, count))
                i += count
            } else {
                i += 1
            }
        }
        
        guard currentRuns.count == rowClues.count else { return false }
        return zip (currentRuns, rowClues).allSatisfy { run, clue in
            run.0 == clue.colorName && run.1 == clue.count
        }
    }
    
    func isColComplete (_ col: Int) -> Bool {
        let colClues = puzzle.colClues [col]
        let column = (0..<puzzle.gridSize).map { grid [$0][col] }
        
        if colClues.isEmpty {
            return column.allSatisfy { $0 == .empty }
        }
        
        var currentRuns: [(String, Int)] = []
        var i = 0
        while i < puzzle.gridSize {
            if case .filled (let color) = column [i] {
                var count = 1
                while i + count < puzzle.gridSize,
                      case .filled (let c2) = column [i + count], c2 == color {
                    count += 1
                }
                currentRuns.append ((color, count))
                i += count
            } else {
                i += 1
            }
        }
        
        guard currentRuns.count == colClues.count else { return false }
        return zip (currentRuns, colClues).allSatisfy { run, clue in
            run.0 == clue.colorName && run.1 == clue.count
        }
    }
    
    func resetPuzzle () {
        grid = Array (repeating: Array (repeating: .empty, count: puzzle.gridSize), count: puzzle.gridSize)
        livesRemaining = 3
        isGameOver = false
        mistakeCount = 0
        startTimer ()
    }
}
