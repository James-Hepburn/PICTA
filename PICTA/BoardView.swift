import SwiftUI

// MARK: - Clue Chip
/// A number on a tile of its color. Reads clearly for every color, unlike colored text.
enum ClueChip {
    static func draw (_ clue: ColorClue, letter: String?, in rect: CGRect, context: GraphicsContext) {
        let chip = rect.insetBy (dx: 0.75, dy: 0.75)
        context.fill (Path (roundedRect: chip, cornerRadius: min (chip.width, chip.height) * 0.22), with: .color (Palette.color (clue.color)))
        let label = "\(clue.count)" + (letter ?? "")
        let fit: CGFloat = switch label.count {
        case 1: 1.05
        case 2: letter == nil ? 0.76 : 0.62
        default: 0.44
        }
        let size = min (chip.height * 0.88, chip.width * fit)
        context.draw (
            Text (label).font (.system (size: size, weight: .heavy, design: .rounded)).foregroundStyle (Palette.ink (on: clue.color)),
            at: CGPoint (x: chip.midX, y: chip.midY))
    }
}

// MARK: - Camera
/// Where the player is looking on a zoomed board. The center is measured in cells, so it survives a rotation.
struct BoardCamera: Equatable {
    var zoom: CGFloat = 1
    var center = CGPoint.zero
    var maxZoom: CGFloat = 1 // set by the board. 1 means the cells are large enough already
    var lastTouched: GridPos?

    var canZoom: Bool { maxZoom > 1.15 }
    var isZoomed: Bool { zoom > 1.01 }

    mutating func toggle (gridSize: Int) {
        if isZoomed {
            zoom = 1
        } else {
            center = lastTouched?.middle ?? CGPoint (x: Double (gridSize) / 2, y: Double (gridSize) / 2)
            zoom = min (maxZoom, max (1.4, maxZoom * 0.85))
        }
    }

    /// Moves the board so that the spot first touched stays under the fingers.
    mutating func follow (_ anchor: CGPoint, to point: CGPoint, zoom newZoom: CGFloat, layout: (BoardCamera) -> BoardLayout) {
        zoom = min (max (newZoom, 1), maxZoom)
        let now = layout (self)
        let wanted = CGPoint (x: anchor.x - (point.x - now.view.midX) / now.cell, y: anchor.y - (point.y - now.view.midY) / now.cell)
        center = wanted
        center = layout (self).center // stay inside the board
    }
}

extension GridPos {
    var middle: CGPoint { CGPoint (x: Double (col) + 0.5, y: Double (row) + 0.5) }
}

// MARK: - Layout
/// Fits the clues and the grid into the space available, whatever the device or window size.
/// When zoomed, the grid scrolls inside `view` while the clues stay at its edges.
struct BoardLayout {
    let n: Int
    let cell: CGFloat
    let clueDepth: CGFloat // length of one clue along its line
    let clueGap: CGFloat // space between the last clue and the grid
    let frame: CGRect // clues and grid together
    let view: CGRect // the part of the frame that shows the grid
    let center: CGPoint // in cells, kept inside the board
    let maxZoom: CGFloat
    private let offset: CGPoint
    static let border: CGFloat = 2

    init (puzzle: NonogramPuzzle, letters: Bool, available: CGSize, camera: BoardCamera = BoardCamera ()) {
        n = puzzle.gridSize
        let ratio: CGFloat = letters ? 0.9 : 0.68
        let rowDepth = CGFloat (max (puzzle.rowClues.map (\.count).max () ?? 1, 1)) * ratio + 0.2
        let colDepth = CGFloat (max (puzzle.colClues.map (\.count).max () ?? 1, 1)) * ratio + 0.2
        let fit = min ((available.width - Self.border) / (CGFloat (n) + rowDepth), (available.height - Self.border) / (CGFloat (n) + colDepth))
        let base = max (1, min (fit, 58))
        maxZoom = base < 28 ? min (3, 44 / base) : 1
        let zoom = min (max (camera.zoom, 1), maxZoom)
        cell = base * zoom
        let clueCell = base * min (zoom, 1.25) // clues grow a little, but leave most of the room to the grid
        clueDepth = clueCell * ratio
        clueGap = clueCell * 0.15

        let left = rowDepth * clueCell, top = colDepth * clueCell
        let full = cell * CGFloat (n)
        let width = max (1, min (full, available.width - left - Self.border))
        let height = max (1, min (full, available.height - top - Self.border))
        let size = CGSize (width: left + width + Self.border, height: top + height + Self.border)
        frame = CGRect (origin: CGPoint (x: (available.width - size.width) / 2, y: (available.height - size.height) / 2), size: size)
        view = CGRect (x: frame.minX + left, y: frame.minY + top, width: width, height: height)
        offset = CGPoint (x: min (max (camera.center.x * cell - width / 2, 0), full - width),
                          y: min (max (camera.center.y * cell - height / 2, 0), full - height))
        center = CGPoint (x: (offset.x + width / 2) / cell, y: (offset.y + height / 2) / cell)
    }

    func rect (_ row: Int, _ col: Int) -> CGRect {
        CGRect (x: view.minX - offset.x + CGFloat (col) * cell, y: view.minY - offset.y + CGFloat (row) * cell, width: cell, height: cell)
    }

    /// A point on the screen, measured in cells.
    func cells (at point: CGPoint) -> CGPoint {
        CGPoint (x: (point.x - view.minX + offset.x) / cell, y: (point.y - view.minY + offset.y) / cell)
    }

    /// The cell at a point. With clamp on, points outside snap to the nearest cell in view.
    func position (at point: CGPoint, clamp: Bool) -> GridPos? {
        guard clamp || view.contains (point) else { return nil }
        let spot = cells (at: point)
        return GridPos (row: Self.snap (spot.y, offset.y, view.height, cell, n), col: Self.snap (spot.x, offset.x, view.width, cell, n))
    }

    /// Only cells at least half in view count, so a stroke can't paint something the player can't see.
    private static func snap (_ value: CGFloat, _ offset: CGFloat, _ length: CGFloat, _ cell: CGFloat, _ n: Int) -> Int {
        let first = max (0, Int ((offset / cell - 0.5).rounded (.up)))
        let last = min (n - 1, Int (((offset + length) / cell - 0.5 + 0.001).rounded (.down)))
        return min (max (Int (value.rounded (.down)), first), max (first, last))
    }

    func shows (_ pos: GridPos) -> Bool { view.insetBy (dx: -1, dy: -1).contains (rect (pos.row, pos.col)) }
}

// MARK: - Board
struct BoardView: View {
    @ObservedObject var vm: PuzzleViewModel
    @Binding var camera: BoardCamera
    @AppStorage(AppSettings.colorLetters) private var letters = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let layout = makeLayout (camera, geo.size)
            BoardCanvas (vm: vm, letters: letters, camera: camera)
                .accessibilityChildren { accessibleGrid (layout) }
                .overlay {
                    BoardTouches (
                        waitsForSecondFinger: layout.maxZoom > 1,
                        canPan: { camera.isZoomed && layout.frame.contains ($0) && !layout.view.contains ($0) },
                        anchor: { layout.cells (at: $0) },
                        zoom: { camera.zoom },
                        onStrokeStart: { point in
                            guard let pos = layout.position (at: point, clamp: false) else { return false }
                            camera.lastTouched = pos
                            vm.stroke (to: pos)
                            return true
                        },
                        onStroke: { point in
                            if let pos = layout.position (at: point, clamp: true) { vm.stroke (to: pos) }
                        },
                        onStrokeEnd: vm.endStroke,
                        onCamera: { anchor, point, zoom in
                            camera.follow (anchor, to: point, zoom: zoom) { makeLayout ($0, geo.size) }
                        },
                        onCameraEnd: {
                            if camera.zoom < 1.08 { withAnimation (reduceMotion ? nil : .snappy) { camera.zoom = 1 } }
                        })
                    .accessibilityHidden (true)
                }
                .onChange (of: layout.maxZoom, initial: true) { _, value in
                    camera.maxZoom = value
                    camera.zoom = min (camera.zoom, value)
                }
                .onChange (of: vm.hintCell) { _, hint in
                    // Bring a hint into view.
                    guard let hint, camera.isZoomed, !layout.shows (hint) else { return }
                    withAnimation (reduceMotion ? nil : .snappy) { camera.center = hint.middle }
                }
        }
    }

    private func makeLayout (_ camera: BoardCamera, _ size: CGSize) -> BoardLayout {
        BoardLayout (puzzle: vm.puzzle, letters: letters, available: size, camera: camera)
    }

    // MARK: VoiceOver
    private func accessibleGrid (_ layout: BoardLayout) -> some View {
        ZStack (alignment: .topLeading) {
            Color.clear // fills the space, so the offsets start at its corner
            ForEach (0..<layout.n, id: \.self) { line in
                Rectangle ()
                    .frame (width: layout.view.minX - layout.frame.minX, height: layout.cell)
                    .offset (x: layout.frame.minX, y: layout.rect (line, 0).minY)
                    .accessibilityLabel ("Row \(line + 1) clues: \(spoken(vm.puzzle.rowClues[line]))")
                Rectangle ()
                    .frame (width: layout.cell, height: layout.view.minY - layout.frame.minY)
                    .offset (x: layout.rect (0, line).minX, y: layout.frame.minY)
                    .accessibilityLabel ("Column \(line + 1) clues: \(spoken(vm.puzzle.colClues[line]))")
            }
            ForEach (0..<(layout.n * layout.n), id: \.self) { i in
                let pos = GridPos (row: i / layout.n, col: i % layout.n)
                Rectangle ()
                    .frame (width: layout.cell, height: layout.cell)
                    .offset (x: layout.rect (pos.row, pos.col).minX, y: layout.rect (pos.row, pos.col).minY)
                    .accessibilityLabel ("Row \(pos.row + 1), column \(pos.col + 1)")
                    .accessibilityValue (value (at: pos))
                    .accessibilityAddTraits (.isButton)
                    .accessibilityIdentifier ("cell_\(pos.row)_\(pos.col)")
                    .accessibilityAction {
                        vm.stroke (to: pos)
                        vm.endStroke ()
                    }
            }
        }
    }

    private func value (at pos: GridPos) -> String {
        switch vm.grid[pos.row][pos.col] {
        case .empty: "unknown"
        case .marked: "blank"
        case .filled: vm.puzzle.solution[pos.row][pos.col].map { Palette.name ($0) } ?? "filled"
        }
    }

    private func spoken (_ clues: [ColorClue]) -> String {
        clues.isEmpty ? "all blank" : clues.map { "\($0.count) \(Palette.name($0.color))" }.joined (separator: ", ")
    }
}

// MARK: - Drawing
/// A view of its own so that zooming can animate.
private struct BoardCanvas: View, Animatable {
    @ObservedObject var vm: PuzzleViewModel
    let letters: Bool
    var camera: BoardCamera

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair (camera.zoom, AnimatablePair (camera.center.x, camera.center.y)) }
        set {
            camera.zoom = newValue.first
            camera.center = CGPoint (x: newValue.second.first, y: newValue.second.second)
        }
    }

    var body: some View {
        Canvas { context, size in
            draw (BoardLayout (puzzle: vm.puzzle, letters: letters, available: size, camera: camera), context)
        }
    }

    private func draw (_ layout: BoardLayout, _ context: GraphicsContext) {
        let n = layout.n, view = layout.view, frame = layout.frame
        context.fill (Path (roundedRect: view.insetBy (dx: -BoardLayout.border, dy: -BoardLayout.border), cornerRadius: 4), with: .color (Theme.gold.opacity (0.8)))
        context.fill (Path (view), with: .color (Theme.board))

        // Each part is clipped to its own area, so a scrolled grid never runs under the clues.
        var grid = context, rows = context, cols = context
        grid.clip (to: Path (view))
        rows.clip (to: Path (CGRect (x: frame.minX, y: view.minY, width: view.minX - frame.minX, height: view.height)))
        cols.clip (to: Path (CGRect (x: view.minX, y: frame.minY, width: view.width, height: view.minY - frame.minY)))

        if let active = vm.strokeCell {
            let glow = GraphicsContext.Shading.color (Theme.parchment.opacity (0.13))
            let cell = layout.rect (active.row, active.col)
            let across = Path (CGRect (x: frame.minX, y: cell.minY, width: frame.width, height: cell.height))
            let down = Path (CGRect (x: cell.minX, y: frame.minY, width: cell.width, height: frame.height))
            rows.fill (across, with: glow)
            cols.fill (down, with: glow)
            grid.fill (across, with: glow)
            grid.fill (down, with: glow)
        }

        for row in 0..<n {
            for col in 0..<n {
                let rect = layout.rect (row, col)
                if rect.intersects (view) { drawCell (GridPos (row: row, col: col), rect, grid) }
            }
        }
        drawLines (layout, grid)
        drawClues (layout, rows: rows, cols: cols)

        if let hint = vm.hintCell {
            grid.stroke (Path (layout.rect (hint.row, hint.col).insetBy (dx: 1, dy: 1)), with: .color (.white), lineWidth: 2.5)
        }
    }

    private func drawCell (_ pos: GridPos, _ rect: CGRect, _ context: GraphicsContext) {
        if (pos.row + pos.col).isMultiple (of: 2) == false {
            context.fill (Path (rect), with: .color (Theme.parchment.opacity (0.045)))
        }
        if vm.wrongCell == pos {
            context.fill (Path (rect), with: .color (Theme.crimson.opacity (0.55)))
            cross (rect, .white, width: 0.14, context)
            return
        }
        switch vm.grid[pos.row][pos.col] {
        case .empty:
            break
        case .marked:
            cross (rect, Theme.parchment.opacity (0.42), width: 0.08, context)
        case .filled:
            guard let key = vm.puzzle.solution[pos.row][pos.col] else { return }
            Tile.draw (Palette.color (key), in: rect, context: context)
            if letters, let letter = vm.puzzle.letter (for: key) {
                context.draw (Text (letter).font (.system (size: rect.width * 0.5, weight: .bold, design: .rounded))
                    .foregroundStyle (Palette.ink (on: key).opacity (0.75)), at: CGPoint (x: rect.midX, y: rect.midY))
            }
        }
    }

    private func cross (_ rect: CGRect, _ color: Color, width: CGFloat, _ context: GraphicsContext) {
        let r = rect.insetBy (dx: rect.width * 0.32, dy: rect.height * 0.32)
        var path = Path ()
        path.move (to: CGPoint (x: r.minX, y: r.minY))
        path.addLine (to: CGPoint (x: r.maxX, y: r.maxY))
        path.move (to: CGPoint (x: r.maxX, y: r.minY))
        path.addLine (to: CGPoint (x: r.minX, y: r.maxY))
        context.stroke (path, with: .color (color), style: StrokeStyle (lineWidth: max (1, rect.width * width), lineCap: .round))
    }

    private func drawLines (_ layout: BoardLayout, _ context: GraphicsContext) {
        let first = layout.rect (0, 0), last = layout.rect (layout.n - 1, layout.n - 1)
        for i in 1..<layout.n {
            let offset = CGFloat (i) * layout.cell
            var path = Path ()
            path.move (to: CGPoint (x: first.minX + offset, y: first.minY))
            path.addLine (to: CGPoint (x: first.minX + offset, y: last.maxY))
            path.move (to: CGPoint (x: first.minX, y: first.minY + offset))
            path.addLine (to: CGPoint (x: last.maxX, y: first.minY + offset))
            let major = i.isMultiple (of: 5)
            context.stroke (path, with: .color (Theme.gold.opacity (major ? 0.75 : 0.18)), lineWidth: major ? 1.5 : 0.5)
        }
    }

    private func drawClues (_ layout: BoardLayout, rows: GraphicsContext, cols: GraphicsContext) {
        let depth = layout.clueDepth
        let side = min (layout.cell, depth * 1.3)
        for line in 0..<layout.n {
            let cell = layout.rect (line, line)
            var rows = rows
            rows.opacity = vm.isRowComplete (line) ? 0.28 : 1
            let rowClues = vm.puzzle.rowClues[line]
            for (i, clue) in rowClues.enumerated () {
                let x = layout.view.minX - layout.clueGap - CGFloat (rowClues.count - i) * depth
                ClueChip.draw (clue, letter: letter (clue), in: CGRect (x: x, y: cell.midY - side / 2, width: depth, height: side), context: rows)
            }
            var cols = cols
            cols.opacity = vm.isColComplete (line) ? 0.28 : 1
            let colClues = vm.puzzle.colClues[line]
            for (i, clue) in colClues.enumerated () {
                let y = layout.view.minY - layout.clueGap - CGFloat (colClues.count - i) * depth
                ClueChip.draw (clue, letter: letter (clue), in: CGRect (x: cell.midX - side / 2, y: y, width: side, height: depth), context: cols)
            }
        }
    }

    private func letter (_ clue: ColorClue) -> String? { letters ? vm.puzzle.letter (for: clue.color) : nil }
}

extension NonogramPuzzle {
    /// A, B, C... in palette order, for players who find colors hard to tell apart.
    func letter (for color: Character) -> String? {
        colors.firstIndex (of: color).map { String (UnicodeScalar (UInt8 (65 + $0))) }
    }
}
