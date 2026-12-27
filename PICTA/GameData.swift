import SwiftUI
import Combine

// MARK: - Palette
/// Puzzle colors. Each one has at least 3:1 contrast against the board (Theme.board).
enum Palette {
    static let entries: [(key: Character, name: String, hex: String)] = [
        ("r", "Red", "DB4A35"),
        ("o", "Orange", "EE8A3C"),
        ("y", "Yellow", "F8D24A"),
        ("u", "Gold", "CC9A2B"),
        ("g", "Green", "6CC065"),
        ("G", "Dark green", "2F8A63"),
        ("t", "Teal", "2FB3AC"),
        ("b", "Blue", "5AA7E8"),
        ("B", "Dark blue", "4470BE"),
        ("p", "Purple", "A565CF"),
        ("l", "Lilac", "D8B0F2"),
        ("k", "Pink", "F492B5"),
        ("w", "White", "F7F2E6"),
        ("s", "Silver", "AEBACB"),
        ("i", "Iron", "77828F"),
        ("n", "Brown", "985D34"),
        ("a", "Tan", "CE9C62"),
        ("h", "Sand", "EEDCA8"),
        ("f", "Skin", "F4BC9A"),
    ]
    static let order = entries.map (\.key)
    private static let colors = Dictionary (uniqueKeysWithValues: entries.map { ($0.key, Color (hex: $0.hex)) })
    private static let names = Dictionary (uniqueKeysWithValues: entries.map { ($0.key, $0.name) })
    private static let darkKeys: Set<Character> = ["r", "G", "B", "p", "i", "n"]

    static func color (_ key: Character) -> Color { colors[key] ?? .clear }
    static func name (_ key: Character) -> String { names[key] ?? "Unknown" }
    static func isKnown (_ key: Character) -> Bool { colors[key] != nil }
    /// Text color that stays readable on top of a palette color.
    static func ink (on key: Character) -> Color { darkKeys.contains (key) ? .white : Theme.board }
}

// MARK: - Game Data
final class GameData: ObservableObject {
    static let shared = GameData ()

    let packs: [NonogramPack]
    /// The daily mosaic comes from these, so everyone gets the same one.
    let freePacks: [NonogramPack]
    private let byID: [String: NonogramPuzzle]

    private init () {
        guard let url = Bundle.main.url (forResource: "Levels", withExtension: "txt"),
              let text = try? String (contentsOf: url, encoding: .utf8) else {
            fatalError ("Levels.txt is missing from the app bundle")
        }
        do {
            packs = try LevelParser.parse (text)
        } catch {
            fatalError ("Levels.txt: \(error)")
        }
        let all = packs.flatMap (\.puzzles)
        freePacks = packs.filter { $0.productID == nil }
        byID = Dictionary (uniqueKeysWithValues: all.map { ($0.id, $0) })
    }

    func puzzle (_ id: String?) -> NonogramPuzzle? { id.flatMap { byID[$0] } }
}

// MARK: - Level Parser
/// Reads Levels.txt. The format is described at the top of that file.
enum LevelParser {
    struct Failure: Error, CustomStringConvertible {
        let description: String
    }

    static func parse (_ text: String) throws -> [NonogramPack] {
        var packs: [NonogramPack] = []
        var header: [String] = []
        var rows: [[Character?]] = []

        func finishLevel () throws {
            guard !header.isEmpty else { return }
            let id = header[0]
            guard !packs.isEmpty else { throw Failure (description: "\(id) comes before any pack") }
            guard !rows.isEmpty, rows.allSatisfy ({ $0.count == rows.count }) else {
                throw Failure (description: "\(id) is not square")
            }
            packs[packs.count - 1].puzzles.append (NonogramPuzzle (
                id: id, title: header[1], fact: header[2], packID: packs[packs.count - 1].id, solution: rows))
            header = []
            rows = []
        }

        for raw in text.split (whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters (in: .whitespaces)
            if line.isEmpty || line.hasPrefix ("//") { continue }
            if line.hasPrefix ("#") {
                try finishLevel ()
                let f = try fields (line, 4...5)
                packs.append (NonogramPack (id: f[0], title: f[1], icon: f[2], accentColor: Color (hex: f[3]),
                                            productID: f.count == 5 ? f[4] : nil, puzzles: []))
            } else if line.hasPrefix ("@") {
                try finishLevel ()
                header = try fields (line, 3...3)
            } else {
                rows.append (try line.map { char in
                    if char == "." { return nil }
                    guard Palette.isKnown (char) else {
                        throw Failure (description: "\(header.first ?? "?") uses unknown color \(char)")
                    }
                    return char
                })
            }
        }
        try finishLevel ()
        return packs
    }

    private static func fields (_ line: String, _ count: ClosedRange<Int>) throws -> [String] {
        let parts = line.dropFirst ().split (separator: "|").map { $0.trimmingCharacters (in: .whitespaces) }
        guard count.contains (parts.count) else { throw Failure (description: "wrong number of fields: \(line)") }
        return parts
    }
}

// MARK: - Daily Puzzle
enum DailyPuzzle {
    private static let prefix = "daily_"

    static func key (for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents ([.year, .month, .day], from: date)
        return String (format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func day (fromID id: String) -> String? {
        id.hasPrefix (prefix) ? String (id.dropFirst (prefix.count)) : nil
    }

    /// One mirrored puzzle per date. Everyone gets the same one, and none repeats until all have been used.
    static func puzzle (for date: Date = Date (), from packs: [NonogramPack], calendar: Calendar = .current) -> NonogramPuzzle {
        let all = packs.flatMap (\.puzzles).filter { $0.gridSize >= 8 }
        let day = calendar.ordinality (of: .day, in: .era, for: date) ?? 0
        var step = 37 // must share no factor with the count, so every puzzle gets a turn
        while gcd (step, all.count) != 1 { step += 1 }
        return all[(day * step) % all.count].mirrored (id: prefix + key (for: date, calendar: calendar))
    }

    private static func gcd (_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd (b, a % b) }
}
