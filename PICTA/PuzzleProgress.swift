import Foundation
import Combine

struct PuzzleRecord: Codable, Equatable {
    var stars: Int
    var bestTime: Int
}

struct SavedGame: Codable, Equatable {
    var cells: String // one CellState raw value per cell, row by row
    var lives: Int
    var mistakes: Int
    var hintsUsed: Int
    var elapsed: Int
}

/// Everything the player has earned. Stored in UserDefaults.
final class PuzzleProgress: ObservableObject {
    static let shared = PuzzleProgress ()

    @Published private(set) var completedPuzzles: Set<String> = []
    @Published private(set) var records: [String: PuzzleRecord] = [:]
    @Published private(set) var dailyDays: Set<String> = []
    @Published private(set) var lastCompleted: String?
    @Published private(set) var inProgress: Set<String> = []

    // "completedPuzzles" is the key used since version 1. Keep it.
    private let completedKey = "completedPuzzles"
    private let recordsKey = "puzzleRecords"
    private let dailyKey = "dailyCompleted"
    private let lastKey = "lastCompleted"
    private let savePrefix = "savedGame."
    private let store: UserDefaults

    init (store: UserDefaults = .standard) {
        self.store = store
        completedPuzzles = Set (store.stringArray (forKey: completedKey) ?? [])
        dailyDays = Set (store.stringArray (forKey: dailyKey) ?? [])
        lastCompleted = store.string (forKey: lastKey)
        if let data = store.data (forKey: recordsKey),
           let saved = try? JSONDecoder ().decode ([String: PuzzleRecord].self, from: data) {
            records = saved
        }
        inProgress = Set (store.dictionaryRepresentation ().keys
            .filter { $0.hasPrefix (savePrefix) }
            .map { String ($0.dropFirst (savePrefix.count)) })
        discardOldDailySaves ()
    }

    // MARK: Completion
    func isCompleted (_ id: String) -> Bool { completedPuzzles.contains (id) }

    func completedCount (in pack: NonogramPack) -> Int {
        pack.puzzles.filter { isCompleted ($0.id) }.count
    }

    func recordWin (_ id: String, stars: Int, time: Int) {
        clearSave (id)
        if let day = DailyPuzzle.day (fromID: id) {
            dailyDays.insert (day)
            store.set(Array (dailyDays), forKey: dailyKey)
            return
        }
        completedPuzzles.insert (id)
        store.set(Array (completedPuzzles), forKey: completedKey)
        lastCompleted = id
        store.set(id, forKey: lastKey)

        let old = records[id]
        records[id] = PuzzleRecord (stars: max (stars, old?.stars ?? 0), bestTime: min (time, old?.bestTime ?? time))
        if let data = try? JSONEncoder ().encode (records) { store.set(data, forKey: recordsKey) }
    }

    // MARK: Daily streak
    /// Consecutive days solved. Today still counts as open until midnight.
    func streak (today: Date = Date (), calendar: Calendar = .current) -> Int {
        var date = today
        if !dailyDays.contains (DailyPuzzle.key (for: date, calendar: calendar)) {
            guard let yesterday = calendar.date (byAdding: .day, value: -1, to: date) else { return 0 }
            date = yesterday
        }
        var count = 0
        while dailyDays.contains (DailyPuzzle.key (for: date, calendar: calendar)) {
            count += 1
            guard let previous = calendar.date (byAdding: .day, value: -1, to: date) else { break }
            date = previous
        }
        return count
    }

    // MARK: Saved games
    func save (_ game: SavedGame, for id: String) {
        guard let data = try? JSONEncoder ().encode (game) else { return }
        store.set(data, forKey: savePrefix + id)
        if !inProgress.contains (id) { inProgress.insert (id) }
    }

    func savedGame (_ id: String) -> SavedGame? {
        store.data (forKey: savePrefix + id).flatMap { try? JSONDecoder ().decode (SavedGame.self, from: $0) }
    }

    func clearSave (_ id: String) {
        store.removeObject (forKey: savePrefix + id)
        inProgress.remove (id)
    }

    private func discardOldDailySaves () {
        let today = DailyPuzzle.key (for: Date ())
        for id in inProgress {
            if let day = DailyPuzzle.day (fromID: id), day != today { clearSave (id) }
        }
    }
}
