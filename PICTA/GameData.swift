import SwiftUI
import Combine

// MARK: - Global Color Palette
struct PictaColors {
    static let map: [String: Color] = [
        "red":         Color (hex: "#C0392B"),
        "darkRed":     Color (hex: "#7B241C"),
        "orange":      Color (hex: "#E67E22"),
        "yellow":      Color (hex: "#F1C40F"),
        "gold":        Color (hex: "#D4AC0D"),
        "green":       Color (hex: "#27AE60"),
        "darkGreen":   Color (hex: "#1E8449"),
        "teal":        Color (hex: "#17A589"),
        "blue":        Color (hex: "#2980B9"),
        "darkBlue":    Color (hex: "#1A5276"),
        "purple":      Color (hex: "#8E44AD"),
        "lightPurple": Color (hex: "#db99f7"),
        "pink":        Color (hex: "#E91E8C"),
        "white":       Color (hex: "#F0EAD6"),
        "cream":       Color (hex: "#FAF0E6"),
        "lightGray":   Color (hex: "#BDC3C7"),
        "gray":        Color (hex: "#7F8C8D"),
        "darkGray":    Color (hex: "#4A4A4A"),
        "brown":       Color (hex: "#795548"),
        "tan":         Color (hex: "#C4A882"),
        "sand":        Color (hex: "#E8D5A3"),
        "black":       Color (hex: "#1C1C1C"),
        "maroon":      Color (hex: "#800000"),
        "silver":      Color (hex: "#C0C0C0"),
        "bronze":      Color (hex: "#CD7F32"),
    ]
}

// MARK: - Color Hex Extension
extension Color {
    init (hex: String) {
        let hex = hex.trimmingCharacters (in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner (string: hex).scanHexInt64 (&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init (.sRGB,
            red: Double (r) / 255,
            green: Double (g) / 255,
            blue: Double (b) / 255,
            opacity: Double (a) / 255)
    }
}

// MARK: - Game Data
class GameData: ObservableObject {
    static let shared = GameData ()

    @Published var packs: [NonogramPack] = []

    init () {
        buildPacks ()
    }

    private func buildPacks () {
        packs = [
            buildRomanLegionPack (),
            buildRomanGodsPack (),
        ]
    }

    // MARK: - Pack 1: Roman Legion
    private func buildRomanLegionPack () -> NonogramPack {
        let puzzles: [NonogramPuzzle] = [
            .build (id: "legion_01", title: "Shield", packID: "legion",
                solution: [
                    [nil, "gray", "gray", "gray", nil],
                    ["gray", "brown", "brown", "brown", "gray"],
                    ["gray", "brown", "brown", "brown", "gray"],
                    ["gray", "brown", "brown", "brown", "gray"],
                    [nil, "gray", "gray", "gray", nil],
                ], colorMap: PictaColors.map),
            .build (id: "legion_02", title: "Gladius", packID: "legion",
                solution: [
                    [nil, nil, "silver", nil, nil],
                    [nil, nil,"silver", nil, nil],
                    [nil, nil, "silver", nil, nil],
                    [nil, "brown", "brown", "brown", nil],
                    [nil, nil, "brown", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "legion_03", title: "Eagle", packID: "legion",
                solution: [
                    [nil, nil, "gold", "gold", nil, nil],
                    [nil, "gold", "gold", "gold", nil, nil],
                    ["gold", nil, "gold", "gold", nil, "gold"],
                    ["gold", "gold", "gold", "gold", "gold", "gold"],
                    ["gold", nil, "gold", "gold", nil, "gold"],
                    [nil, "gold", "gold", "gold", "gold", nil],
                ], colorMap: PictaColors.map),
            .build (id: "legion_04", title: "Galea", packID: "legion",
                solution: [
                    [nil, nil, "red", "red", nil, nil],
                    ["silver", "silver", "red", "red", "silver", "silver"],
                    ["silver", "silver", "silver", "silver", "silver", "silver"],
                    ["silver", nil, nil, nil, nil, "silver"],
                    ["silver", "silver", nil, nil, "silver", "silver"],
                    [nil, "silver", nil, nil, "silver", nil],
                ], colorMap: PictaColors.map),
            .build (id: "legion_05", title: "SPQR Banner", packID: "legion",
                solution: [
                    ["red", "red", "red", "red", "red", "red", "red"],
                    ["red", "red", "gold", "red", "gold", "red", "red"],
                    ["red", "gold", "red", "red", "red", "gold", "red"],
                    ["red", "gold", "red", "red", "red", "gold", "red"],
                    ["red", "gold", "red", "red", "red", "gold", "red"],
                    ["red", "red", "gold", "gold", "gold", "red", "red"],
                    ["red", "red", "red", "red", "red", "red", "red"],
                ], colorMap: PictaColors.map),
            .build (id: "legion_06", title: "Laurel Wreath", packID: "legion",
                solution: [
                    [nil, nil, "green", nil, "green", nil, nil],
                    [nil, "green", "brown", nil, "brown", "green", nil],
                    ["green", "brown", nil, nil, nil, "brown", "green"],
                    ["green", "brown", nil, nil, nil, "brown", "green"],
                    ["green", "brown", nil, nil, nil, "brown", "green"],
                    [nil, "green", "brown", "brown", "brown", "green", nil],
                    [nil, nil, "green", "green", "green", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "legion_07", title: "Fasces", packID: "legion",
                solution: [
                    [nil, nil, "gray", "gray", "gray", "gray", nil, nil],
                    [nil, "gray", "gray", "gray", "gray", "brown", nil, nil],
                    [nil, "gray", "gray", "gray", "brown", "brown", nil, nil],
                    [nil, nil, nil, nil, "brown", "brown", nil, nil],
                    [nil, nil, nil, nil, "brown", "brown", nil, nil],
                    [nil, nil, nil, nil, "brown", "brown", nil, nil],
                    [nil, nil, nil, nil, "brown", "brown", nil, nil],
                    [nil, nil, nil, nil, "brown", "brown", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "legion_08", title: "Signum", packID: "legion",
                solution: [
                    [nil, "brown", "brown", "brown", "brown", "brown", "brown", nil],
                    [nil, nil, nil, "brown", "brown", nil, nil, nil],
                    [nil, nil, "silver", "silver", "silver", "silver", nil, nil],
                    [nil, nil, "silver", "silver", "silver", "silver", nil, nil],
                    [nil, nil, nil, "brown", "brown", nil, nil, nil],
                    [nil, nil, "silver", "silver", "silver", "silver", nil, nil],
                    [nil, nil, "silver", "silver", "silver", "silver", nil, nil],
                    [nil, nil, nil, "brown", "brown", nil, nil, nil],
                ], colorMap: PictaColors.map),
        ]
        return NonogramPack (
            id: "legion", title: "Roman Legion",
            icon: "shield.lefthalf.filled",
            accentColor: Color (hex: "#C0392B"),
            backgroundColors: [Color (hex: "#1A0A00"), Color (hex: "#3D0C02")],
            puzzles: puzzles)
    }
    
    // MARK: - Pack 2: Roman Gods
    private func buildRomanGodsPack () -> NonogramPack {
        let puzzles: [NonogramPuzzle] = [
            .build (id: "gods_01", title: "Jupiter", packID: "gods",
                solution: [
                    [nil, "black", nil, nil, nil, nil],
                    ["black", "yellow", "black", nil, nil, nil],
                    ["black", "yellow", "yellow", "black", nil, nil],
                    [nil, "black", "yellow", "yellow", "black", nil],
                    [nil, nil, "black", "yellow", "yellow", "black"],
                    [nil, nil, nil, "black", "black", nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_02", title: "Saturn", packID: "gods",
                solution: [
                    ["silver", "silver", "silver", "silver", "silver", nil],
                    ["silver", nil, nil, nil, "silver", nil],
                    ["silver", "silver", nil, nil, nil, nil],
                    [nil, "silver", "silver", "silver", nil, nil],
                    [nil, nil, "brown", "silver", nil, nil],
                    [nil, nil, "brown", "brown", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_03", title: "Vulcan", packID: "gods",
                solution: [
                    [nil, nil, nil, "red", "red", "red", nil],
                    [nil, nil, "red", "orange", "orange", "red", nil],
                    [nil, "red", "orange", "yellow", "orange", "orange", "red"],
                    ["red", "orange", "yellow", "yellow", "yellow", "orange", "red"],
                    ["red", "orange", "orange", "yellow", "yellow", "orange", "red"],
                    [nil, "red", "orange", "orange", "orange", "red", nil],
                    [nil, nil, "red", "red", "red", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_04", title: "Bacchus", packID: "gods",
                solution: [
                    [nil, nil, nil, "brown", nil, nil, nil],
                    ["purple", "purple", "purple", "purple", "purple", "purple", nil],
                    ["purple", "lightPurple", "lightPurple", "purple", "lightPurple", "purple", "purple"],
                    ["purple", "lightPurple", "purple", "purple", "purple", "lightPurple", "purple"],
                    ["purple", "purple", "purple", "lightPurple", "purple", "purple", "purple"],
                    [nil, "purple", "lightPurple", "lightPurple", "purple", "purple", nil],
                    [nil, "purple", "purple", "purple", "purple", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_05", title: "Venus", packID: "gods",
                solution: [
                    ["cream", nil, nil, "gold", "gold", nil, nil, "cream"],
                    ["cream", "cream", nil, nil, nil, nil, "cream", "cream"],
                    ["cream", "cream", "cream", nil, nil, "cream", "cream", "cream"],
                    ["cream", "red", "red", nil, nil, "red", "red", "cream"],
                    [nil, "red", "red", "red", "red", "red", "red", nil],
                    [nil, "red", "red", "red", "red", "red", "red", nil],
                    [nil, nil, "red", "red", "red", "red", nil, nil],
                    [nil, nil, nil, "red", "red", nil, nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_06", title: "Apollo", packID: "gods",
                solution: [
                    [nil, "gold", "red", nil, "gray", "red", "gold", nil],
                    [nil, nil, "gold", nil, "gray", "gold", nil, nil],
                    [nil, "gold", "gray", nil, "gray", nil, "gold", nil],
                    ["gold", nil, "gray", nil, "gray", nil, "gray", "gold"],
                    ["gold", nil, "gray", nil, "gray", nil, "gray", "gold"],
                    ["gold", nil, "gray", nil, "gray", nil, "gray", "gold"],
                    [nil, "gold", "gold", "gold", "gold", "gold", "gold", nil],
                    [nil, nil, "red", "red", "red", "red", nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_07", title: "Diana", packID: "gods",
                solution: [
                    [nil, nil, nil, nil, nil, nil, nil, nil, nil],
                    [nil, nil, nil, "brown", "brown", nil, nil, nil, nil],
                    [nil, nil, nil, "cream", nil, "brown", nil, nil, nil],
                    ["black", nil, nil, "cream", nil, "brown", nil, "gray", nil],
                    ["black", "black", "brown", "cream", "brown", "brown", "brown", "gray", "gray"],
                    ["black", nil, nil, "cream", nil, "brown", nil, "gray", nil],
                    [nil, nil, nil, "cream", nil, "brown", nil, nil, nil],
                    [nil, nil, nil, "brown", "brown", nil, nil, nil, nil],
                    [nil, nil, nil, nil, nil, nil, nil, nil, nil],
                ], colorMap: PictaColors.map),
            .build (id: "gods_08", title: "Pluto", packID: "gods",
                solution: [
                    [nil, nil, nil, "black", "black", "black", nil, nil, nil],
                    [nil, nil, "black", "black", "darkGray", "black", "black", "darkGray", nil],
                    [nil, nil, "black", "black", "black", "black", "darkGray", "darkGray", "darkGray"],
                    [nil, nil, "black", "black", "black", "black", nil, nil, nil],
                    [nil, "black", "black", "black", "black", "black", "black", nil, nil],
                    ["black", "black", "black", "black", "black", "black", "black", nil, nil],
                    ["black", "black", "black", "black", "black", "black", "black", nil, nil],
                    ["black", nil, nil, "darkGray", nil, nil, "darkGray", nil, nil],
                    [nil, nil, "darkGray", nil, "darkGray", "darkGray", nil, "darkGray", nil],
                ], colorMap: PictaColors.map),
        ]
        return NonogramPack (
            id: "gods", title: "Roman Gods",
            icon: "bolt.fill",
            accentColor: Color (hex: "#4A90D9"),
            backgroundColors: [Color (hex: "#0A0A1A"), Color (hex: "#0D1A3D")],
            puzzles: puzzles)
    }
}
