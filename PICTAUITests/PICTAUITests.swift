import XCTest

/// Plays through the real app: solve a level, leave and resume one, lose one.
final class PICTAUITests: XCTestCase {
    private let app = XCUIApplication ()

    override func setUp () {
        continueAfterFailure = false
        // Launch arguments override stored values, so each run starts as a new player.
        app.launchArguments = ["-skipIntro", "-completedPuzzles", "()", "-settings.seenHowTo", "YES", "-settings.relaxed", "NO", "-settings.colorLetters", "NO"]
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
