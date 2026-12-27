import Foundation

/// Every achievement is worked out from saved progress, so players also get those they earned in older versions.
struct Achievement: Identifiable {
    let id: String // the Game Center ID is "picta." + id. Never change one after release.
    let title: String
    let detail: String
    let icon: String // SF Symbol
    let points: Int
    let goal: Int
    let count: @MainActor (PuzzleProgress, GameData) -> Int

    var gameCenterID: String { "picta." + id }

    func value (_ progress: PuzzleProgress, _ data: GameData = .shared) -> Int { min (count (progress, data), goal) }
    func isEarned (_ progress: PuzzleProgress, _ data: GameData = .shared) -> Bool { value (progress, data) >= goal }

    static func earned (_ progress: PuzzleProgress) -> Set<String> {
        Set (all.filter { $0.isEarned (progress) }.map (\.id))
    }

    static let all: [Achievement] = [
        Achievement (id: "first_mosaic", title: "First Tesserae", detail: "Solve a level.",
                     icon: "square.grid.3x3.fill", points: 10, goal: 1) { p, _ in p.completedPuzzles.count },
        Achievement (id: "solve_10", title: "Apprentice", detail: "Solve 10 levels.",
                     icon: "hammer.fill", points: 20, goal: 10) { p, _ in p.completedPuzzles.count },
        Achievement (id: "solve_50", title: "Mosaicist", detail: "Solve 50 levels.",
                     icon: "paintpalette.fill", points: 50, goal: 50) { p, _ in p.completedPuzzles.count },
        Achievement (id: "solve_all", title: "Pride of Rome", detail: "Solve all 100 Roman levels.",
                     icon: "crown.fill", points: 100, goal: 100) { p, d in d.freePacks.reduce (0) { $0 + p.completedCount (in: $1) } },
        Achievement (id: "collection_1", title: "Collector", detail: "Finish a collection.",
                     icon: "checkmark.seal.fill", points: 30, goal: 1, count: { finishedPacks ($0, $1) }),
        Achievement (id: "collection_5", title: "Curator", detail: "Finish five collections.",
                     icon: "building.columns.fill", points: 50, goal: 5, count: { finishedPacks ($0, $1) }),
        Achievement (id: "flawless_1", title: "Flawless", detail: "Earn three stars on a level.",
                     icon: "star.fill", points: 10, goal: 1, count: { p, _ in flawless (p) }),
        Achievement (id: "stars_150", title: "Stargazer", detail: "Earn 150 stars.",
                     icon: "sparkles", points: 50, goal: 150) { p, _ in p.records.values.reduce (0) { $0 + $1.stars } },
        Achievement (id: "flawless_100", title: "Perfectionist", detail: "Earn three stars on 100 levels.",
                     icon: "rosette", points: 100, goal: 100, count: { p, _ in flawless (p) }),
        Achievement (id: "swift", title: "Swift as Mercury", detail: "Solve a level at least 10 wide in under two minutes.",
                     icon: "hare.fill", points: 40, goal: 1) { p, d in
                         p.records.filter { $1.bestTime < 120 && (d.puzzle ($0)?.gridSize ?? 0) >= 10 }.count
                     },
        Achievement (id: "grand_design", title: "Grand Design", detail: "Earn three stars on a 15×15 level.",
                     icon: "square.grid.4x3.fill", points: 40, goal: 1) { p, d in
                         p.records.filter { $1.stars == 3 && (d.puzzle ($0)?.gridSize ?? 0) >= 15 }.count
                     },
        Achievement (id: "daily_1", title: "Carpe Diem", detail: "Solve a daily mosaic.",
                     icon: "sun.max.fill", points: 10, goal: 1) { p, _ in p.dailyDays.count },
        Achievement (id: "streak_7", title: "Seven Hills", detail: "Solve the daily mosaic seven days in a row.",
                     icon: "flame.fill", points: 40, goal: 7) { p, _ in p.longestStreak },
        Achievement (id: "daily_30", title: "Creature of Habit", detail: "Solve 30 daily mosaics.",
                     icon: "calendar", points: 50, goal: 30) { p, _ in p.dailyDays.count },
    ]

    private static func finishedPacks (_ progress: PuzzleProgress, _ data: GameData) -> Int {
        data.packs.filter { progress.completedCount (in: $0) == $0.puzzles.count }.count
    }

    private static func flawless (_ progress: PuzzleProgress) -> Int {
        progress.records.values.filter { $0.stars == 3 }.count
    }
}
