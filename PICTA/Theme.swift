import SwiftUI

// MARK: - Color Hex
extension Color {
    /// Six digit RGB hex, with or without a leading #.
    init (hex: String) {
        let value = UInt32 (hex.trimmingCharacters (in: CharacterSet (charactersIn: "#")), radix: 16) ?? 0
        self.init (.sRGB,
                  red: Double (value >> 16 & 0xFF) / 255,
                  green: Double (value >> 8 & 0xFF) / 255,
                  blue: Double (value & 0xFF) / 255)
    }
}

// MARK: - Theme
enum Theme {
    static let parchment = Color (hex: "F5DEB3")
    static let gold = Color (hex: "E0BC5E")
    static let deepGold = Color (hex: "A07830")
    static let umber = Color (hex: "3D1208")
    static let board = Color (hex: "241915")
    static let boardAlt = Color (hex: "2E211C")
    static let crimson = Color (hex: "E5533D")

    static let goldGradient = LinearGradient (colors: [parchment, Color (hex: "C9A84C")], startPoint: .top, endPoint: .bottom)
}

// MARK: - Fresco Background
struct FrescoBackground: View {
    var body: some View {
        ZStack {
            LinearGradient (colors: [Color (hex: "7E3324"), Color (hex: "8F3B28"), Color (hex: "54200F")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient (colors: [Color (hex: "D4956A").opacity (0.28), .clear],
                           center: .top, startRadius: 0, endRadius: 520)
            tesserae
        }
        .ignoresSafeArea ()
        .accessibilityHidden (true)
    }

    /// Faint mosaic texture. The pattern is fixed so it never flickers between redraws.
    private var tesserae: some View {
        Canvas { context, size in
            let side: CGFloat = 22
            for row in 0...Int (size.height / side) {
                for col in 0...Int (size.width / side) {
                    let noise = (row * 73 + col * 151 + row * col * 17) % 11
                    guard noise < 5 else { continue }
                    let rect = CGRect (x: CGFloat (col) * side + 1, y: CGFloat (row) * side + 1, width: side - 2, height: side - 2)
                    let color = noise < 2 ? Color.black.opacity (0.07) : Theme.parchment.opacity (0.015 * Double (noise))
                    context.fill (Path (roundedRect: rect, cornerRadius: 2), with: .color (color))
                }
            }
        }
    }
}

// MARK: - Meander
/// A Greek key border, as used around Roman mosaics.
struct Meander: View {
    var body: some View {
        Canvas { context, size in
            let u = size.height / 5
            let unit = u * 6
            let count = Int (size.width / unit)
            let inset = (size.width - CGFloat (count) * unit) / 2
            var path = Path ()
            for i in 0..<count {
                let x = inset + CGFloat (i) * unit
                let points: [(CGFloat, CGFloat)] = [(0, 4.5), (0, 0.5), (5, 0.5), (5, 3.5), (2.5, 3.5), (2.5, 2)]
                path.move (to: CGPoint (x: x + u / 2, y: points[0].1 * u))
                for p in points.dropFirst () { path.addLine (to: CGPoint (x: x + u / 2 + p.0 * u, y: p.1 * u)) }
                path.move (to: CGPoint (x: x + u / 2, y: 4.5 * u))
                path.addLine (to: CGPoint (x: x + u / 2 + unit, y: 4.5 * u))
            }
            context.stroke (path, with: .color (Theme.gold.opacity (0.75)), style: StrokeStyle (lineWidth: max (1, u * 0.6), lineCap: .square))
        }
        .frame (height: 15)
        .accessibilityHidden (true)
    }
}

// MARK: - Tile drawing
enum Tile {
    /// One glazed mosaic tile with a lit top edge and a shaded bottom edge.
    static func draw (_ color: Color, in rect: CGRect, context: GraphicsContext) {
        let gap = max (0.5, rect.width * 0.035)
        let tile = rect.insetBy (dx: gap, dy: gap)
        let radius = tile.width * 0.14
        let edge = max (0.75, tile.width * 0.09)
        let shape = Path (roundedRect: tile, cornerRadius: radius)
        context.fill (shape, with: .color (color))
        var clipped = context
        clipped.clip (to: shape)
        clipped.fill (Path (CGRect (x: tile.minX, y: tile.minY, width: tile.width, height: edge)), with: .color (.white.opacity (0.28)))
        clipped.fill (Path (CGRect (x: tile.minX, y: tile.maxY - edge, width: tile.width, height: edge)), with: .color (.black.opacity (0.24)))
    }
}

// MARK: - Mosaic
/// The finished picture.
struct MosaicView: View {
    let puzzle: NonogramPuzzle
    var reveal: Double = 1 // 0...1, tiles appear from the center out

    var body: some View {
        Canvas { context, size in
            let n = puzzle.gridSize
            let side = size.width / CGFloat (n)
            let middle = Double (n - 1) / 2
            context.fill (Path (CGRect (origin: .zero, size: size)), with: .color (Theme.board))
            for row in 0..<n {
                for col in 0..<n {
                    guard let key = puzzle.solution[row][col] else { continue }
                    let distance = hypot (Double (row) - middle, Double (col) - middle) / (middle * 1.42)
                    guard reveal >= 1 || distance < reveal else { continue }
                    let rect = CGRect (x: CGFloat (col) * side, y: CGFloat (row) * side, width: side, height: side)
                    Tile.draw (Palette.color (key), in: rect, context: context)
                }
            }
        }
        .aspectRatio (1, contentMode: .fit)
        .accessibilityElement ()
        .accessibilityLabel ("Mosaic: \(puzzle.title)")
    }
}

// MARK: - Shared pieces
struct GoldButtonStyle: ButtonStyle {
    func makeBody (configuration: Configuration) -> some View {
        configuration.label
            .font (.system (.headline, design: .serif, weight: .bold))
            .foregroundStyle (Theme.umber)
            .frame (maxWidth: .infinity, minHeight: 54)
            .background (Theme.goldGradient, in: RoundedRectangle (cornerRadius: 12))
            .shadow (color: Theme.umber.opacity (0.5), radius: 8, y: 4)
            .scaleEffect (configuration.isPressed ? 0.97 : 1)
    }
}

struct QuietButtonStyle: ButtonStyle {
    func makeBody (configuration: Configuration) -> some View {
        configuration.label
            .font (.system (.subheadline, design: .serif, weight: .semibold))
            .foregroundStyle (Theme.parchment)
            .frame (maxWidth: .infinity, minHeight: 46)
            .background (Theme.umber.opacity (configuration.isPressed ? 0.8 : 0.5), in: RoundedRectangle (cornerRadius: 12))
            .overlay (RoundedRectangle (cornerRadius: 12).stroke (Theme.gold.opacity (0.35)))
    }
}

struct Panel: ViewModifier {
    func body (content: Content) -> some View {
        content
            .background (Theme.umber.opacity (0.55), in: RoundedRectangle (cornerRadius: 14))
            .overlay (RoundedRectangle (cornerRadius: 14).stroke (Theme.gold.opacity (0.28)))
    }
}

extension View {
    func panel () -> some View { modifier (Panel ()) }

    /// Shared navigation bar look for the list screens.
    func romanNavigation (_ title: String) -> some View {
        navigationTitle (title)
            .navigationBarTitleDisplayMode (.inline)
            .toolbarBackground (.hidden, for: .navigationBar)
            .background (FrescoBackground ())
    }
}

struct StarRow: View {
    let stars: Int
    var size: CGFloat = 10

    var body: some View {
        HStack (spacing: size * 0.2) {
            ForEach (0..<3, id: \.self) { i in
                Image (systemName: i < stars ? "star.fill" : "star")
                    .font (.system (size: size))
                    .foregroundStyle (i < stars ? Theme.gold : Theme.parchment.opacity (0.35))
            }
        }
        .accessibilityElement ()
        .accessibilityLabel ("\(stars) of 3 stars")
    }
}

struct ProgressBar: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack (alignment: .leading) {
                Capsule ().fill (Theme.parchment.opacity (0.14))
                Capsule ().fill (Theme.gold).frame (width: geo.size.width * min (max (value, 0), 1))
            }
        }
        .frame (height: 5)
        .accessibilityHidden (true)
    }
}
