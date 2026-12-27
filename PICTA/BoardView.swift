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

// MARK: - Layout
/// Fits the clues and the grid into the space available, whatever the device or window size.
struct BoardLayout {
    let cell: CGFloat
    let clueDepth: CGFloat // length of one clue along its line
    let left: CGFloat
    let top: CGFloat
    let n: Int
    static let border: CGFloat = 2

    init (puzzle: NonogramPuzzle, letters: Bool, available: CGSize) {
        n = puzzle.gridSize
        let ratio: CGFloat = letters ? 0.9 : 0.68
        let rowDepth = CGFloat (max (puzzle.rowClues.map (\.count).max () ?? 1, 1)) * ratio + 0.2
        let colDepth = CGFloat (max (puzzle.colClues.map (\.count).max () ?? 1, 1)) * ratio + 0.2
        let fit = min ((available.width - Self.border) / (CGFloat (n) + rowDepth), (available.height - Self.border) / (CGFloat (n) + colDepth))
        cell = max (1, min (fit, 58))
        clueDepth = cell * ratio
        left = rowDepth * cell
        top = colDepth * cell
    }

    var size: CGSize { CGSize (width: left + cell * CGFloat (n) + Self.border, height: top + cell * CGFloat (n) + Self.border) }

    func rect (_ row: Int, _ col: Int) -> CGRect {
        CGRect (x: left + CGFloat (col) * cell, y: top + CGFloat (row) * cell, width: cell, height: cell)
    }

    /// The cell at a point. With clamp on, points outside snap to the nearest edge.
    func position (at point: CGPoint, clamp: Bool) -> GridPos? {
        let row = Int (((point.y - top) / cell).rounded (.down))
        let col = Int (((point.x - left) / cell).rounded (.down))
        if clamp { return GridPos (row: min (max (row, 0), n - 1), col: min (max (col, 0), n - 1)) }
        return (0..<n).contains (row) && (0..<n).contains (col) ? GridPos (row: row, col: col) : nil
    }
}

// MARK: - Board
struct BoardView: View {
    @ObservedObject var vm: PuzzleViewModel
    @AppStorage(AppSettings.colorLetters) private var letters = false
    @State private var isDragging = false

    var body: some View {
        GeometryReader { geo in
            let layout = BoardLayout (puzzle: vm.puzzle, letters: letters, available: geo.size)
            Canvas { context, _ in draw (layout, context) }
                .frame (width: layout.size.width, height: layout.size.height)
                .contentShape (Rectangle ())
                .gesture (
                    DragGesture (minimumDistance: 0)
                        .onChanged { value in
                            // A stroke must begin on the grid, but may run past its edge.
                            guard isDragging || layout.position (at: value.startLocation, clamp: false) != nil,
                                  let pos = layout.position (at: isDragging ? value.location : value.startLocation, clamp: true) else { return }
                            isDragging = true
                            vm.stroke (to: pos)
                        }
                        .onEnded { _ in
                            isDragging = false
                            vm.endStroke ()
                        }
                )
                .accessibilityChildren { accessibleGrid (layout) }
                .position (x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    // MARK: Drawing
    private func draw (_ layout: BoardLayout, _ context: GraphicsContext) {
        let n = layout.n
        let gridRect = CGRect (x: layout.left, y: layout.top, width: layout.cell * CGFloat (n), height: layout.cell * CGFloat (n))
        context.fill (Path (roundedRect: gridRect.insetBy (dx: -BoardLayout.border, dy: -BoardLayout.border), cornerRadius: 4), with: .color (Theme.gold.opacity (0.8)))
        context.fill (Path (gridRect), with: .color (Theme.board))

        if let active = vm.strokeCell {
            let glow = GraphicsContext.Shading.color (Theme.parchment.opacity (0.13))
            context.fill (Path (CGRect (x: 0, y: layout.rect (active.row, 0).minY, width: layout.size.width, height: layout.cell)), with: glow)
            context.fill (Path (CGRect (x: layout.rect (0, active.col).minX, y: 0, width: layout.cell, height: layout.size.height)), with: glow)
        }

        for row in 0..<n {
            for col in 0..<n { drawCell (GridPos (row: row, col: col), layout.rect (row, col), context) }
        }
        drawLines (layout, gridRect, context)
        drawClues (layout, context)

        if let hint = vm.hintCell {
            context.stroke (Path (layout.rect (hint.row, hint.col).insetBy (dx: 1, dy: 1)), with: .color (.white), lineWidth: 2.5)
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

    private func drawLines (_ layout: BoardLayout, _ grid: CGRect, _ context: GraphicsContext) {
        for i in 1..<layout.n {
            let offset = CGFloat (i) * layout.cell
            var path = Path ()
            path.move (to: CGPoint (x: grid.minX + offset, y: grid.minY))
            path.addLine (to: CGPoint (x: grid.minX + offset, y: grid.maxY))
            path.move (to: CGPoint (x: grid.minX, y: grid.minY + offset))
            path.addLine (to: CGPoint (x: grid.maxX, y: grid.minY + offset))
            let major = i.isMultiple (of: 5)
            context.stroke (path, with: .color (Theme.gold.opacity (major ? 0.75 : 0.18)), lineWidth: major ? 1.5 : 0.5)
        }
    }

    private func drawClues (_ layout: BoardLayout, _ context: GraphicsContext) {
        let depth = layout.clueDepth
        for line in 0..<layout.n {
            var rows = context
            rows.opacity = vm.isRowComplete (line) ? 0.28 : 1
            let rowClues = vm.puzzle.rowClues[line]
            for (i, clue) in rowClues.enumerated () {
                let x = layout.left - layout.cell * 0.15 - CGFloat (rowClues.count - i) * depth
                let height = min (layout.cell, depth * 1.3)
                let y = layout.rect (line, 0).midY - height / 2
                ClueChip.draw (clue, letter: letter (clue), in: CGRect (x: x, y: y, width: depth, height: height), context: rows)
            }
            var cols = context
            cols.opacity = vm.isColComplete (line) ? 0.28 : 1
            let colClues = vm.puzzle.colClues[line]
            for (i, clue) in colClues.enumerated () {
                let y = layout.top - layout.cell * 0.15 - CGFloat (colClues.count - i) * depth
                let width = min (layout.cell, depth * 1.3)
                let x = layout.rect (0, line).midX - width / 2
                ClueChip.draw (clue, letter: letter (clue), in: CGRect (x: x, y: y, width: width, height: depth), context: cols)
            }
        }
    }

    private func letter (_ clue: ColorClue) -> String? { letters ? vm.puzzle.letter (for: clue.color) : nil }

    // MARK: VoiceOver
    private func accessibleGrid (_ layout: BoardLayout) -> some View {
        ZStack (alignment: .topLeading) {
            ForEach (0..<layout.n, id: \.self) { line in
                Rectangle ()
                    .frame (width: layout.left, height: layout.cell)
                    .offset (x: 0, y: layout.rect (line, 0).minY)
                    .accessibilityLabel ("Row \(line + 1) clues: \(spoken(vm.puzzle.rowClues[line]))")
                Rectangle ()
                    .frame (width: layout.cell, height: layout.top)
                    .offset (x: layout.rect (0, line).minX, y: 0)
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

extension NonogramPuzzle {
    /// A, B, C... in palette order, for players who find colors hard to tell apart.
    func letter (for color: Character) -> String? {
        colors.firstIndex (of: color).map { String (UnicodeScalar (UInt8 (65 + $0))) }
    }
}
