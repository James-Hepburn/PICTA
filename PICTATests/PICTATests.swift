import StoreKit
import StoreKitTest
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
        XCTAssertEqual (GameData.shared.packs.count, 12)
        XCTAssertEqual (GameData.shared.freePacks.flatMap (\.puzzles).count, 100)
        XCTAssertEqual (puzzles.count, 124)
        XCTAssertEqual (Set (puzzles.map (\.id)).count, puzzles.count, "duplicate ID")
        for puzzle in puzzles {
            XCTAssertFalse (puzzle.fact.isEmpty, puzzle.id)
            XCTAssertLessThanOrEqual ((puzzle.rowClues + puzzle.colClues).map (\.count).max () ?? 0, 8, "\(puzzle.id) has too many clues to read")
        }
        for achievement in Achievement.all {
            XCTAssertNotNil (UIImage (systemName: achievement.icon), "\(achievement.icon) is not an SF Symbol")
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
        let packs = GameData.shared.freePacks
        let count = packs.flatMap (\.puzzles).filter { $0.gridSize >= 8 }.count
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

// MARK: - Zoom
@MainActor
final class ZoomTests: XCTestCase {
    private let phone = CGSize (width: 369, height: 560)
    private var large: NonogramPuzzle { GameData.shared.puzzle ("pompeii_10")! }

    private func layout (_ camera: BoardCamera? = nil) -> BoardLayout {
        BoardLayout (puzzle: large, letters: false, available: phone, camera: camera ?? BoardCamera ())
    }

    private func zoomedCamera (at center: CGPoint) -> BoardCamera {
        var camera = BoardCamera ()
        camera.maxZoom = layout ().maxZoom
        camera.zoom = camera.maxZoom
        camera.center = center
        return camera
    }

    func testOnlySmallCellsZoom () {
        XCTAssertGreaterThan (layout ().maxZoom, 1.8)
        XCTAssertEqual (BoardLayout (puzzle: large, letters: false, available: CGSize (width: 1000, height: 1000)).maxZoom, 1)
        XCTAssertEqual (BoardLayout (puzzle: GameData.shared.puzzle ("legion_01")!, letters: false, available: phone).maxZoom, 1)
    }

    func testEveryCellIsFoundWhereItIsDrawn () {
        for camera in [BoardCamera (), zoomedCamera (at: .zero), zoomedCamera (at: CGPoint (x: 7, y: 9)), zoomedCamera (at: CGPoint (x: 99, y: 99))] {
            let layout = layout (camera)
            var seen = 0
            for row in 0..<15 {
                for col in 0..<15 {
                    let rect = layout.rect (row, col), middle = CGPoint (x: rect.midX, y: rect.midY)
                    guard layout.view.insetBy (dx: 1, dy: 1).contains (middle) else { continue }
                    XCTAssertEqual (layout.position (at: middle, clamp: false), GridPos (row: row, col: col))
                    seen += 1
                }
            }
            XCTAssertGreaterThan (seen, camera.isZoomed ? 25 : 224)
            XCTAssertTrue (CGRect (origin: .zero, size: phone).insetBy (dx: -1, dy: -1).contains (layout.frame), "board spills over")
        }
    }

    /// A drag that runs past the edge must not paint cells that are scrolled out of view.
    func testStrokesStopAtTheEdgeOfTheView () {
        let layout = layout (zoomedCamera (at: CGPoint (x: 7.5, y: 7.5)))
        let end = layout.position (at: CGPoint (x: 5000, y: layout.view.midY), clamp: true)!
        XCTAssertLessThan (end.col, 14)
        XCTAssertTrue (layout.view.contains (CGPoint (x: layout.rect (end.row, end.col).midX, y: layout.view.midY)))
        XCTAssertNil (layout.position (at: CGPoint (x: layout.frame.minX + 2, y: layout.view.midY), clamp: false), "clues are not cells")
    }

    func testPinchKeepsTheTouchedCellUnderTheFingers () {
        var camera = zoomedCamera (at: .zero)
        camera.zoom = 1
        let start = layout (camera)
        let spot = CGPoint (x: start.view.midX, y: start.view.midY)
        let anchor = start.cells (at: spot)
        camera.follow (anchor, to: spot, zoom: 2) { self.layout ($0) }
        let after = layout (camera).cells (at: spot)
        XCTAssertEqual (after.x, anchor.x, accuracy: 0.01)
        XCTAssertEqual (after.y, anchor.y, accuracy: 0.6) // the board may meet its edge
        camera.follow (anchor, to: spot, zoom: 50) { self.layout ($0) }
        XCTAssertEqual (camera.zoom, camera.maxZoom)
    }
}

// MARK: - Accounts
@MainActor
final class SharingTests: XCTestCase {
    private final class FakeCloud: CloudStore {
        var data: Data?
        var writes = 0
        func data (forKey key: String) -> Data? { data }
        func set (_ value: Any?, forKey key: String) { data = value as? Data; writes += 1 }
        func synchronize () -> Bool { true }
    }

    private func device (_ name: String) -> PuzzleProgress {
        let store = UserDefaults (suiteName: name)!
        store.removePersistentDomain (forName: name)
        return PuzzleProgress (store: store)
    }

    func testTwoDevicesEndUpTheSameAndThenGoQuiet () {
        let cloud = FakeCloud (), a = device ("PICTA.a"), b = device ("PICTA.b")
        let syncA = CloudSync (cloud: cloud, progress: a), syncB = CloudSync (cloud: cloud, progress: b)
        a.recordWin ("legion_01", stars: 1, time: 50)
        a.recordWin ("daily_2026-12-26", stars: 3, time: 9)
        b.recordWin ("legion_01", stars: 3, time: 90)
        b.recordWin ("gods_02", stars: 2, time: 70)
        syncA.sync (); syncB.sync (); syncA.sync ()
        XCTAssertEqual (a.completedPuzzles, ["legion_01", "gods_02"])
        XCTAssertEqual (a.completedPuzzles, b.completedPuzzles)
        XCTAssertEqual (a.records, b.records)
        XCTAssertEqual (a.records["legion_01"], PuzzleRecord (stars: 3, bestTime: 50))
        XCTAssertEqual (b.dailyDays, ["2026-12-26"])
        let writes = cloud.writes
        for _ in 0..<3 { syncA.sync (); syncB.sync () }
        XCTAssertEqual (cloud.writes, writes, "devices keep answering each other")
    }

    func testMergedProgressIsSavedAndUnreadableDataIsLeftAlone () {
        let cloud = FakeCloud (), a = device ("PICTA.a")
        cloud.data = try? JSONEncoder ().encode (ProgressSnapshot (completed: ["sea_01"]))
        CloudSync (cloud: cloud, progress: a).sync ()
        XCTAssertTrue (PuzzleProgress (store: UserDefaults (suiteName: "PICTA.a")!).isCompleted ("sea_01"))
        cloud.data = Data ("newer".utf8)
        CloudSync (cloud: cloud, progress: a).sync ()
        XCTAssertEqual (cloud.data, Data ("newer".utf8))
    }

    func testAchievements () {
        let progress = device ("PICTA.a")
        XCTAssertTrue (Achievement.earned (progress).isEmpty)
        for n in 1...10 { progress.recordWin (String (format: "legion_%02d", n), stars: 2, time: 500) }
        XCTAssertEqual (Achievement.earned (progress), ["first_mosaic", "solve_10", "collection_1"])
        for day in ["2026-12-29", "2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02", "2027-01-03"] { progress.recordWin ("daily_" + day, stars: 3, time: 1) }
        XCTAssertEqual (progress.longestStreak, 6)
        progress.recordWin ("daily_2027-01-04", stars: 3, time: 1)
        progress.recordWin ("pompeii_10", stars: 3, time: 100)
        XCTAssertTrue (Achievement.earned (progress).isSuperset (of: ["daily_1", "streak_7", "grand_design", "swift", "flawless_1"]))
        XCTAssertEqual (Set (Achievement.all.map (\.id)).count, Achievement.all.count)
        XCTAssertLessThanOrEqual (Achievement.all.reduce (0) { $0 + $1.points }, 1000)
    }

    /// "Pride of Rome" must not need a purchase.
    func testAllFreeLevelsEarnTheTopAchievement () {
        let progress = device ("PICTA.a")
        for puzzle in GameData.shared.freePacks.flatMap (\.puzzles) { progress.recordWin (puzzle.id, stars: 3, time: 60) }
        XCTAssertEqual (Achievement.all.filter { !$0.isEarned (progress) && !["streak_7", "daily_1", "daily_30"].contains ($0.id) }.map (\.id), [])
    }

    func testWinReportsNewAchievementsOnce () {
        let store = UserDefaults (suiteName: "PICTA.a")!
        let progress = device ("PICTA.a")
        func win () -> [String] {
            let vm = PuzzleViewModel (puzzle: makePuzzle (["r"], id: "one"), progress: progress, settings: store, sounds: nil)
            vm.stroke (to: GridPos (row: 0, col: 0))
            return vm.newAchievements.map (\.id)
        }
        XCTAssertEqual (win (), ["first_mosaic", "flawless_1"])
        XCTAssertEqual (win (), [])
    }
}

// MARK: - Store
@MainActor
final class StoreTests: XCTestCase {
    func testBuyKeepAndRefund () async throws {
        let file = URL (filePath: #filePath).deletingLastPathComponent ().deletingLastPathComponent ().appending (path: "PICTA.storekit")
        let session = try SKTestSession (contentsOf: file)
        session.resetToDefaultState ()
        session.clearTransactions ()
        session.disableDialogs = true
        defer { session.clearTransactions () }

        let defaults = UserDefaults (suiteName: "PICTA.store")!
        defaults.removePersistentDomain (forName: "PICTA.store")
        let ids = GameData.shared.packs.compactMap (\.productID)
        XCTAssertEqual (ids.count, 2)
        let egypt = GameData.shared.packs [10], greece = GameData.shared.packs [11]
        let store = Store (productIDs: ids, defaults: defaults)
        XCTAssertTrue (store.isUnlocked (GameData.shared.packs [0]))
        XCTAssertFalse (store.isListed (egypt), "a pack that can't be sold must stay hidden")
        XCTAssertEqual (store.playable (egypt).count, 1)

        await store.loadProductsPatiently ()
        XCTAssertEqual (store.products.count, 2, "IDs in Levels.txt and PICTA.storekit differ")
        await store.buy (try XCTUnwrap (store.product (for: egypt)))
        XCTAssertNil (store.message)
        XCTAssertTrue (store.isUnlocked (egypt))
        XCTAssertFalse (store.isUnlocked (greece))
        XCTAssertEqual (store.playable (egypt).count, 12)

        let offline = Store (productIDs: ids, defaults: defaults)
        XCTAssertTrue (offline.isUnlocked (egypt), "must open without a connection")

        let fresh = Store (productIDs: ids, defaults: UserDefaults (suiteName: "PICTA.store2")!)
        await fresh.refreshOwned ()
        XCTAssertTrue (fresh.isUnlocked (egypt), "another device must get the purchase")

        try session.refundTransaction (identifier: UInt (try XCTUnwrap (session.allTransactions ().first).identifier))
        for _ in 0..<20 where store.isUnlocked (egypt) {
            try await Task.sleep (for: .milliseconds (250))
            await store.refreshOwned ()
        }
        XCTAssertFalse (store.isUnlocked (egypt), "a refund must lock the pack")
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
