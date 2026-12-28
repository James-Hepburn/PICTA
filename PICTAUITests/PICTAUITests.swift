import XCTest

/// Plays through the real app: solve a level, leave and resume one, lose one.
final class PICTAUITests: XCTestCase {
    private let app = XCUIApplication ()

    override func setUp () {
        continueAfterFailure = false
        // Launch arguments override stored values, so each run starts as a new player.
        app.launchArguments = ["-skipIntro", "-noAccounts", "-completedPuzzles", "()", "-settings.seenHowTo", "YES", "-settings.relaxed", "NO", "-settings.colorLetters", "NO"]
    }

    @MainActor
    private func open (pack: String, level: String) {
        app.buttons ["play"].tap ()
        app.descendants (matching: .any) ["pack_\(pack)"].firstMatch.tap ()
        app.descendants (matching: .any) ["level_\(level)"].firstMatch.tap ()
        XCTAssertTrue (app.buttons ["mark"].waitForExistence (timeout: 5))
    }

    @MainActor
    private func cell (_ row: Int, _ col: Int) -> XCUIElement {
        app.descendants (matching: .any) ["cell_\(row)_\(col)"].firstMatch
    }

    @MainActor
    private func snap (_ name: String) {
        let shot = XCTAttachment (screenshot: XCUIScreen.main.screenshot ())
        shot.name = name
        shot.lifetime = .keepAlways
        add (shot)
    }

    @MainActor
    private func drag (_ from: XCUIElement, _ to: XCUIElement) {
        let middle = CGVector (dx: 0.5, dy: 0.5)
        from.coordinate (withNormalizedOffset: middle).press (forDuration: 0.05, thenDragTo: to.coordinate (withNormalizedOffset: middle))
    }

    @MainActor
    func testSolveFirstLevelThenGoToNext () {
        app.launch ()
        snap ("1 Home")
        app.buttons ["play"].tap ()
        snap ("2 Collections")
        app.descendants (matching: .any) ["pack_legion"].firstMatch.tap ()
        snap ("3 Levels")
        app.descendants (matching: .any) ["level_legion_01"].firstMatch.tap ()
        XCTAssertTrue (app.buttons ["mark"].waitForExistence (timeout: 5))

        // .rrr. / rryrr / rryrr / rryrr / .rrr.
        app.buttons ["color_r"].tap ()
        drag (cell (0, 1), cell (0, 3))
        drag (cell (4, 1), cell (4, 3))
        drag (cell (1, 0), cell (3, 0))
        drag (cell (1, 4), cell (3, 4))
        snap ("4 Playing")
        drag (cell (1, 1), cell (3, 1))
        drag (cell (1, 3), cell (3, 3))
        app.buttons ["color_y"].tap ()
        drag (cell (1, 2), cell (3, 2))

        XCTAssertTrue (app.staticTexts ["solvedTitle"].waitForExistence (timeout: 5))
        sleep (2)
        snap ("5 Solved")
        app.buttons ["next"].tap ()
        XCTAssertTrue (app.staticTexts ["Level 2"].waitForExistence (timeout: 5))
    }

    @MainActor
    func testDailyWithColorLettersInLandscape () {
        app.launchArguments [app.launchArguments.count - 1] = "YES"
        app.launch ()
        app.buttons ["daily"].tap ()
        XCTAssertTrue (app.buttons ["mark"].waitForExistence (timeout: 5))
        app.buttons ["hint"].tap ()
        snap ("8 Daily with letters")
        XCUIDevice.shared.orientation = .landscapeLeft // iPad only; iPhone stays upright
        defer { XCUIDevice.shared.orientation = .portrait }
        sleep (2)
        snap ("9 Landscape")
        XCTAssertTrue (app.buttons ["hint"].isHittable)
    }

    /// On an iPad the cells are large enough, so there is nothing to zoom.
    @MainActor
    func testZoom () throws {
        app.launch ()
        open (pack: "pompeii", level: "pompeii_10")
        let zoom = app.buttons ["zoom"]
        try XCTSkipUnless (zoom.waitForExistence (timeout: 2), "no zoom at this size")
        app.buttons ["color_r"].tap () // wrong for almost every cell, so a stray touch would cost a life
        let lives = app.descendants (matching: .any) ["lives"].firstMatch
        let small = cell (7, 7).frame.width

        app.pinch (withScale: 2.5, velocity: 2)
        XCTAssertGreaterThan (cell (7, 7).frame.width, small * 1.5)
        XCTAssertEqual (lives.label, "3 lives left", "a pinch painted a cell")
        snap ("10 Zoomed")

        // Paint while zoomed. The cell in the middle is orange.
        app.buttons ["color_o"].tap ()
        cell (7, 7).tap ()
        XCTAssertEqual (cell (7, 7).value as? String, "Orange")
        XCTAssertEqual (lives.label, "3 lives left")

        // A finger dragged on the clues moves the board.
        let before = cell (7, 7).frame
        let clues = app.coordinate (withNormalizedOffset: .zero).withOffset (CGVector (dx: 60, dy: before.midY))
        clues.press (forDuration: 0.05, thenDragTo: clues.withOffset (CGVector (dx: 0, dy: 90)))
        XCTAssertGreaterThan (cell (7, 7).frame.midY, before.midY + 40)
        XCTAssertEqual (lives.label, "3 lives left")

        zoom.tap ()
        sleep (1)
        XCTAssertEqual (cell (7, 7).frame.width, small, accuracy: 1)
        zoom.tap ()
        sleep (1)
        XCTAssertGreaterThan (cell (7, 7).frame.width, small * 1.5)
        snap ("11 Zoomed with button")
    }

    @MainActor
    func testMenus () {
        app.launch ()
        app.buttons ["Achievements"].tap ()
        XCTAssertTrue (app.staticTexts ["Achievements"].waitForExistence (timeout: 5))
        snap ("12 Achievements")
        app.buttons ["Done"].tap ()

        app.buttons ["Settings"].tap ()
        let support = app.descendants (matching: .any) ["Support"].firstMatch
        for _ in 0..<4 where !(support.exists && support.isHittable) { app.swipeUp () }
        XCTAssertTrue (support.isHittable)
        XCTAssertTrue (app.descendants (matching: .any) ["Privacy Policy"].firstMatch.isHittable)
        snap ("13 Settings")
        app.buttons ["Done"].tap ()

        app.buttons ["play"].tap ()
        let last = app.descendants (matching: .any) ["pack_treasures"].firstMatch
        for _ in 0..<6 where !(last.exists && last.isHittable) { app.swipeUp () }
        XCTAssertTrue (last.isHittable)
        snap ("14 Last collections")
        last.tap ()
        XCTAssertTrue (app.descendants (matching: .any) ["level_treasures_02"].firstMatch.waitForExistence (timeout: 5))
        snap ("15 Treasures")
    }

    /// iOS hides "Save Image" unless the app says why it saves pictures.
    @MainActor
    func testShareAndSaveAMosaic () {
        app.launch ()
        open (pack: "legion", level: "legion_01")
        app.buttons ["color_r"].tap ()
        drag (cell (0, 1), cell (0, 3))
        drag (cell (4, 1), cell (4, 3))
        for col in [0, 1, 3, 4] { drag (cell (1, col), cell (3, col)) }
        app.buttons ["color_y"].tap ()
        drag (cell (1, 2), cell (3, 2))
        let share = app.buttons ["Share mosaic"]
        XCTAssertTrue (share.waitForExistence (timeout: 10))
        for _ in 0..<4 where !share.isHittable { app.swipeUp () }
        share.tap ()
        sleep (4)
        snap ("16 Share")
        let more = app.descendants (matching: .any) ["View More"].firstMatch // newer versions of iOS fold the list
        if more.exists { more.tap (); sleep (2) }
        let save = app.descendants (matching: .any) ["Save Image"].firstMatch
        XCTAssertTrue (save.waitForExistence (timeout: 5))
        snap ("16 Share options")
        save.tap ()
        let allow = XCUIApplication (bundleIdentifier: "com.apple.springboard").buttons ["Allow"].firstMatch
        if allow.waitForExistence (timeout: 5) { snap ("17 Permission"); allow.tap () }
        sleep (2)
        XCTAssertEqual (app.state, .runningForeground)
    }

    @MainActor
    func testLargeLevelResumesThenRunsOutOfLives () {
        app.launch ()
        open (pack: "pompeii", level: "pompeii_10")
        app.buttons ["hint"].tap ()
        app.buttons ["color_i"].tap ()
        drag (cell (2, 0), cell (2, 14))
        snap ("6 Large level")
        XCTAssertEqual (cell (2, 7).value as? String, "Iron")

        app.buttons ["Back"].tap ()
        app.descendants (matching: .any) ["level_pompeii_10"].firstMatch.tap ()
        XCTAssertEqual (cell (2, 7).value as? String, "Iron", "progress was lost")

        app.buttons ["color_r"].tap ()
        for col in 0..<3 { cell (13, col + 3).tap () }
        XCTAssertTrue (app.buttons ["retry"].waitForExistence (timeout: 5))
        snap ("7 Game over")
        app.buttons ["retry"].tap ()
        XCTAssertEqual (cell (2, 7).value as? String, "unknown")
    }
}
