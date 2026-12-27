import XCTest

/// Takes the pictures for the App Store. Skipped in normal test runs. Use Tools/make_screenshots.sh.
final class StoreScreenshots: XCTestCase {
    private let app = XCUIApplication ()
    private var levels: [(id: String, rows: [String])] = []

    override func setUpWithError () throws {
        try XCTSkipUnless (ProcessInfo.processInfo.environment["STORE_SCREENSHOTS"] == "1", "only for App Store pictures")
        continueAfterFailure = false
        let file = URL (filePath: #filePath).deletingLastPathComponent ().deletingLastPathComponent ().appending (path: "PICTA/Levels.txt")
        for line in try String (contentsOf: file, encoding: .utf8).split (separator: "\n") {
            if line.hasPrefix ("@") {
                levels.append ((line.dropFirst ().split (separator: "|")[0].trimmingCharacters (in: .whitespaces), []))
            } else if !line.hasPrefix ("//"), !line.hasPrefix ("#"), !levels.isEmpty {
                levels[levels.count - 1].rows.append (String (line))
            }
        }
    }

    /// A game saved partway. Launch arguments can hold data as hex, which leaves the real save alone.
    private func save (_ id: String, seconds: Int, isDone: (Int, Int) -> Bool) -> [String] {
        let rows = levels.first { $0.id == id }!.rows
        let cells = rows.enumerated ().flatMap { r, row in
            row.enumerated ().map { c, key in isDone (r, c) ? (key == "." ? "x" : "#") : "." }
        }.joined ()
        return ["-savedGame." + id, hex (#"{"cells":"\#(cells)","lives":3,"mistakes":0,"hintsUsed":0,"elapsed":\#(seconds)}"#)]
    }

    private func hex (_ text: String) -> String { "<" + text.utf8.map { String (format: "%02x", $0) }.joined () + ">" }

    private func progress () -> [String] {
        // Three collections finished, others under way.
        let counts = ["legion": 10, "gods": 10, "colosseum": 7, "architecture": 6, "myths": 10, "life": 5, "beasts": 9, "sea": 7, "pompeii": 4]
        let solved = levels.map (\.id).filter { id in
            let parts = id.split (separator: "_")
            return Int (parts[1])! <= counts[String (parts[0])] ?? 0
        }
        let records = solved.enumerated ().map { i, id in #""\#(id)":{"stars":\#(i % 5 == 3 ? 2 : 3),"bestTime":\#(95 + i * 7)}"# }
        let format = DateFormatter ()
        format.locale = Locale (identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        let days = (1...12).map { "\"" + format.string (from: Date (timeIntervalSinceNow: -86_400 * Double ($0))) + "\"" }
        return ["-completedPuzzles", "(" + solved.joined (separator: ",") + ")",
                "-puzzleRecords", hex ("{" + records.joined (separator: ",") + "}"),
                "-dailyCompleted", "(" + days.joined (separator: ",") + ")",
                "-lastCompleted", "beasts_09"]
    }

    @MainActor
    private func launch (_ extra: [String] = []) {
        app.launchArguments = ["-skipIntro", "-noAccounts", "-settings.seenHowTo", "YES", "-settings.relaxed", "NO", "-settings.colorLetters", "NO"] + progress () + extra
        app.launch ()
    }

    @MainActor
    private func open (_ id: String) {
        app.buttons ["play"].tap ()
        tap ("pack_" + id.split (separator: "_")[0])
        tap ("level_" + id)
        XCTAssertTrue (app.buttons ["mark"].waitForExistence (timeout: 10))
    }

    @MainActor
    private func tap (_ id: String) {
        let item = app.descendants (matching: .any) [id].firstMatch
        XCTAssertTrue (item.waitForExistence (timeout: 10))
        for _ in 0..<4 where !item.isHittable { app.swipeUp () }
        item.tap ()
    }

    @MainActor
    private func snap (_ name: String) {
        sleep (1)
        let shot = XCTAttachment (screenshot: XCUIScreen.main.screenshot ())
        shot.name = name
        shot.lifetime = .keepAlways
        add (shot)
    }

    @MainActor
    func testBoards () {
        launch (save ("sea_08", seconds: 187) { r, c in r < 7 || (r < 10 && c < 7) })
        open ("sea_08")
        app.buttons ["color_n"].tap ()
        snap ("1 board")

        app.terminate ()
        launch (save ("pompeii_10", seconds: 341) { r, c in !(r == 14 && c == 14) })
        open ("pompeii_10")
        app.buttons ["color_n"].tap ()
        app.descendants (matching: .any) ["cell_14_14"].firstMatch.tap ()
        XCTAssertTrue (app.staticTexts ["solvedTitle"].waitForExistence (timeout: 10))
        sleep (2)
        snap ("2 solved")

        app.terminate ()
        launch (save ("pompeii_09", seconds: 96) { r, c in r < 8 && r + c < 15 })
        open ("pompeii_09")
        app.buttons ["color_u"].tap ()
        if app.buttons ["zoom"].waitForExistence (timeout: 2) { app.buttons ["zoom"].tap () }
        snap ("3 zoom")
    }

    @MainActor
    func testMenus () {
        launch ()
        snap ("6 home")
        app.buttons ["Achievements"].tap ()
        snap ("7 achievements")
        app.buttons ["Done"].tap ()
        app.buttons ["play"].tap ()
        snap ("4 collections")
        tap ("pack_beasts")
        snap ("5 gallery")
    }
}
