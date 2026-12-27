import XCTest
@testable import PICTA

@MainActor
final class LevelTests: XCTestCase {
    private var puzzles: [NonogramPuzzle] { GameData.shared.packs.flatMap (\.puzzles) }

    /// The important one: every level must have a single solution that logic alone can reach.
    func testEveryLevelSolvesWithoutGuessing () {
        for puzzle in puzzles {
            var solver = LineSolver (puzzle: puzzle)
            while solver.pass () {}
            XCTAssertTrue (solver.isSolved, "\(puzzle.id) \(puzzle.title) needs a guess")
            for row in 0..<puzzle.gridSize {
                for col in 0..<puzzle.gridSize where solver.isKnown (row, col) {
                    XCTAssertEqual (solver.grid [row][col], LineSolver.bit (puzzle.solution [row][col], in: puzzle), puzzle.id)
                }
            }
        }
    }

    func testSolverRejectsAnAmbiguousLevel () {
        let puzzle = makePuzzle (["r.", ".r"])
        var solver = LineSolver (puzzle: puzzle)
        while solver.pass () {}
        XCTAssertFalse (solver.isSolved)
    }

    func testLevelsAreWellFormed () {
        XCTAssertEqual (GameData.shared.packs.count, 10)
        XCTAssertEqual (puzzles.count, 100)
        XCTAssertEqual (Set (puzzles.map (\.id)).count, puzzles.count, "duplicate ID")
        for puzzle in puzzles {
            XCTAssertFalse (puzzle.fact.isEmpty, puzzle.id)
            XCTAssertLessThanOrEqual ((puzzle.rowClues + puzzle.colClues).map (\.count).max () ?? 0, 8, "\(puzzle.id) has too many clues to read")
        }
        for pack in GameData.shared.packs {
            XCTAssertNotNil (UIImage (systemName: pack.icon), "\(pack.icon) is not an SF Symbol")
        }
    }

    /// Progress is stored by ID, so version 3 IDs must never disappear.
    func testVersion3LevelIDsStillExist () {
        for pack in ["legion", "gods", "colosseum", "architecture", "myths"] {
            for n in 1...10 {
                XCTAssertNotNil (GameData.shared.puzzle (String (format: "%@_%02d", pack, n)))
            }
        }
    }

    func testParserRejectsBadLevels () {
        XCTAssertThrowsError (try LevelParser.parse ("# a | A | star | FFFFFF\n@ x | X | fact\nrz\nrr"), "unknown color")
        XCTAssertThrowsError (try LevelParser.parse ("# a | A | star | FFFFFF\n@ x | X | fact\nrrr\nrr"), "not square")
    }

    func testDailyDoesNotRepeatUntilAllAreUsed () {
        let packs = GameData.shared.packs
        let count = puzzles.filter { $0.gridSize >= 8 }.count
        let titles = (0..<count).map { DailyPuzzle.puzzle (for: Date (timeIntervalSince1970: 1_800_000_000 + Double ($0) * 86_400), from: packs, calendar: utc).title }
        XCTAssertEqual (Set (titles).count, count)
    }
}

@MainActor
final class GameplayTests: XCTestCase {
    private var store: UserDefaults!
    private let suite = "PICTATests"

    override func setUp () async throws {
        store = UserDefaults (suiteName: suite)
        store.removePersistentDomain (forName: suite)
        store.set (true, forKey: AppSettings.autoMark)
        store.set (false, forKey: AppSettings.relaxed)
    }

    // r r .
    // . b .
    // r . .
    private let puzzle = makePuzzle (["rr.", ".b.", "r.."])

    private func makeGame () -> PuzzleViewModel {
        PuzzleViewModel (puzzle: puzzle, progress: PuzzleProgress (store: store), settings: store, sounds: nil)
    }

    private func tap (_ vm: PuzzleViewModel, _ row: Int, _ col: Int) {
        vm.stroke (to: GridPos (row: row, col: col))
        vm.endStroke ()
    }

    func testWinRecordsStarsAndTime () {
        let progress = PuzzleProgress (store: store)
        let vm = PuzzleViewModel (puzzle: puzzle, progress: progress, settings: store, sounds: nil)
        vm.tick ()
        vm.tool = .paint ("r")
        tap (vm, 0, 0); tap (vm, 0, 1); tap (vm, 2, 0)
        XCTAssertFalse (vm.isSolved)
        vm.tool = .paint ("b")
        tap (vm, 1, 1)
        XCTAssertTrue (vm.isSolved)
        XCTAssertEqual (progress.records ["test"], PuzzleRecord (stars: 3, bestTime: 1))
        XCTAssertTrue (PuzzleProgress (store: store).isCompleted ("test"), "not saved to disk")
        XCTAssertNil (progress.savedGame ("test"))
    }

    func testWrongMoveCostsOneLifeAndLeavesCellEmpty () {
        let vm = makeGame ()
        vm.tool = .paint ("b")
        tap (vm, 0, 0)
        XCTAssertEqual (vm.lives, 2)
        XCTAssertEqual (vm.grid [0][0], .empty)
        vm.tool = .mark
        tap (vm, 0, 0)
        XCTAssertEqual (vm.lives, 1)
    }

    /// In version 3 this wiped the correct tile and cost a life.
    func testFilledCellsAreLocked () {
        let vm = makeGame ()
        vm.tool = .paint ("r")
        tap (vm, 0, 0)
        vm.tool = .paint ("b")
        tap (vm, 0, 0)
        XCTAssertEqual (vm.grid [0][0], .filled)
        XCTAssertEqual (vm.lives, 3)
    }

    func testLivesNeverGoBelowZeroAndRetryResets () {
        let vm = makeGame ()
        vm.tick ()
        vm.tool = .paint ("b")
        for _ in 0..<6 { tap (vm, 0, 0) }
        XCTAssertEqual (vm.lives, 0)
        XCTAssertTrue (vm.isGameOver)
        vm.restart ()
        XCTAssertEqual (vm.lives, 3)
        XCTAssertEqual (vm.elapsed, 0)
        XCTAssertTrue (vm.isPlaying)
    }

    func testDragStaysOnOneLineAndStopsAtFirstMistake () {
        let vm = makeGame ()
        vm.tool = .paint ("r")
        vm.stroke (to: GridPos (row: 0, col: 0))
        vm.stroke (to: GridPos (row: 0, col: 1))
        vm.stroke (to: GridPos (row: 1, col: 1)) // drifts down: ignored
        XCTAssertEqual (vm.lives, 3)
        XCTAssertEqual (vm.grid [0][1], .filled)
        vm.endStroke ()

        store.set (false, forKey: AppSettings.autoMark)
        let other = PuzzleViewModel (puzzle: makePuzzle (["r..", "...", "..."], id: "other"), progress: PuzzleProgress (store: store), settings: store, sounds: nil)
        other.tool = .paint ("r")
        other.stroke (to: GridPos (row: 1, col: 0))
        other.stroke (to: GridPos (row: 1, col: 2))
        XCTAssertEqual (other.mistakes, 1, "one drag must cost at most one life")
    }

    func testFinishedLinesAreMarked () {
        let vm = makeGame ()
        vm.tool = .paint ("r")
        tap (vm, 2, 0)
        XCTAssertEqual (vm.grid [2], [.filled, .marked, .marked])
    }

    func testRelaxedModeNeverEnds () {
        store.set (true, forKey: AppSettings.relaxed)
        let vm = makeGame ()
        vm.tool = .paint ("b")
        for _ in 0..<5 { tap (vm, 0, 0) }
        XCTAssertTrue (vm.isPlaying)
        XCTAssertEqual (vm.lives, 3)
        XCTAssertEqual (vm.stars, 1)
    }

    func testGameResumes () {
        let vm = makeGame ()
        vm.tick ()
        vm.tool = .paint ("r")
        tap (vm, 0, 0)
        vm.tool = .paint ("b")
        tap (vm, 0, 1)
        let resumed = makeGame ()
        XCTAssertEqual (resumed.grid, vm.grid)
        XCTAssertEqual (resumed.lives, 2)
        XCTAssertEqual (resumed.elapsed, 1)
    }

    func testSaveIsDroppedWhenArtChanges () {
        let vm = makeGame ()
        vm.tool = .paint ("r")
        tap (vm, 0, 0)
        let changed = PuzzleViewModel (puzzle: makePuzzle ([".r.", ".b.", "r.."]), progress: PuzzleProgress (store: store), settings: store, sounds: nil)
        XCTAssertTrue (changed.grid.allSatisfy { $0.allSatisfy { $0 == .empty } })
    }

    func testHintsAreLimitedAndCorrect () {
        let vm = PuzzleViewModel (puzzle: GameData.shared.packs [0].puzzles [9], progress: PuzzleProgress (store: store), settings: store, sounds: nil)
        for _ in 0..<5 { vm.useHint () }
        XCTAssertEqual (vm.hintsUsed, 3)
        XCTAssertEqual (vm.lives, 3)
        XCTAssertEqual (vm.grid.flatMap { $0 }.filter { $0 == .filled }.count, 3)
    }

    func testVersion3ProgressCarriesOver () {
        store.set (["legion_01", "myths_10"], forKey: "completedPuzzles")
        let progress = PuzzleProgress (store: store)
        XCTAssertTrue (progress.isCompleted ("legion_01"))
        XCTAssertEqual (progress.completedCount (in: GameData.shared.packs [4]), 1)
    }

    func testStreak () {
        let progress = PuzzleProgress (store: store)
        let today = Date (timeIntervalSince1970: 1_800_000_000)
        func solve (daysAgo: Int) {
            let day = utc.date (byAdding: .day, value: -daysAgo, to: today)!
            progress.recordWin ("daily_" + DailyPuzzle.key (for: day, calendar: utc), stars: 3, time: 1)
        }
        XCTAssertEqual (progress.streak (today: today, calendar: utc), 0)
        solve (daysAgo: 1); solve (daysAgo: 2); solve (daysAgo: 4)
        XCTAssertEqual (progress.streak (today: today, calendar: utc), 2, "today still open")
        solve (daysAgo: 0)
        XCTAssertEqual (progress.streak (today: today, calendar: utc), 3)
        XCTAssertTrue (progress.completedPuzzles.isEmpty, "dailies are not pack levels")
    }
}

private let utc: Calendar = {
    var calendar = Calendar (identifier: .gregorian)
    calendar.timeZone = TimeZone (identifier: "UTC")!
    return calendar
}()

@MainActor
private func makePuzzle (_ rows: [String], id: String = "test") -> NonogramPuzzle {
    NonogramPuzzle (id: id, title: "Test", fact: "Fact", packID: "test", solution: rows.map { $0.map { $0 == "." ? nil : $0 } })
}
