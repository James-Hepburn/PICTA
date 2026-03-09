import SwiftUI

struct PuzzleView: View {
    let puzzle: NonogramPuzzle
    @StateObject private var vm: PuzzleViewModel
    @Environment(\.dismiss) var dismiss
    
    init (puzzle: NonogramPuzzle) {
        self.puzzle = puzzle
        _vm = StateObject (wrappedValue: PuzzleViewModel (puzzle: puzzle))
    }
    
    var body: some View {
        ZStack {
            background
            
            VStack (spacing: 0) {
                puzzleHeader
                
                ScrollView {
                    VStack (spacing: 20) {
                        NonogramGridView (vm: vm)
                            .padding (.horizontal, 16)
                            .padding (.top, 16)
                        
                        ColorPaletteView (vm: vm)
                            .padding (.horizontal, 20)
                        
                        actionRow
                            .padding (.horizontal, 20)
                            .padding (.bottom, 40)
                    }
                }
            }
            
            if vm.showCelebration {
                CelebrationView (puzzle: puzzle) {
                    dismiss ()
                }
                .transition (.opacity)
            }
            
            if vm.isGameOver {
                GameOverView (puzzle: puzzle) {
                    dismiss ()
                } onRetry: {
                    vm.resetPuzzle ()
                }
                .transition (.opacity)
            }
        }
        .navigationBarHidden (true)
        .animation (.easeInOut (duration: 0.4), value: vm.showCelebration)
        .animation (.easeInOut (duration: 0.4), value: vm.isGameOver)
    }
    
    // MARK: - Background
    var background: some View {
        ZStack {
            LinearGradient (
                colors: [
                    Color (hex: "#8B3A2A"),
                    Color (hex: "#A0442E"),
                    Color (hex: "#7A3020"),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            LinearGradient (
                colors: [
                    Color (hex: "#D4956A").opacity (0.3),
                    Color.clear,
                    Color (hex: "#C4845A").opacity (0.15),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            LinearGradient (
                colors: [Color (hex: "#5C1F10").opacity (0.4), Color.clear],
                startPoint: .topLeading,
                endPoint: .center
            )
            
            LinearGradient (
                colors: [Color.clear, Color (hex: "#3D1208").opacity (0.5)],
                startPoint: .center,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea ()
    }
    
    // MARK: - Header
    var puzzleHeader: some View {
        HStack {
            Button (action: {
                vm.stopTimer ()
                dismiss ()
            }) {
                Image (systemName: "chevron.left")
                    .font (.system (size: 18, weight: .semibold))
                    .foregroundColor (Color (hex: "#C9A84C"))
                    .frame (width: 44, height: 44)
            }
            
            Spacer ()
            
            VStack (spacing: 3) {
                Text (puzzle.title.uppercased ())
                    .font (.system (size: 14, weight: .black, design: .monospaced))
                    .tracking (2)
                    .foregroundColor (Color (hex: "#F5DEB3"))
                
                HStack (spacing: 8) {
                    Label (vm.timeString, systemImage: "clock")
                        .font (.system (size: 11, weight: .regular, design: .monospaced))
                        .foregroundColor (Color (hex: "#C9A84C").opacity (0.8))
                    
                    HStack (spacing: 3) {
                        ForEach (0..<3, id: \.self) { i in
                            Image (systemName: i < vm.livesRemaining ? "heart.fill" : "heart")
                                .font (.system (size: 11))
                                .foregroundColor (i < vm.livesRemaining
                                    ? Color (hex: "#C0392B")
                                    : Color (hex: "#F5DEB3").opacity (0.25))
                        }
                    }
                }
            }
            
            Spacer ()
            
            Color.clear.frame (width: 44, height: 44)
        }
        .padding (.horizontal, 12)
        .padding (.top, 60)
        .padding (.bottom, 12)
    }
    
    // MARK: - Action Row
    var actionRow: some View {
        HStack (spacing: 12) {
            actionButton (icon: "eraser.fill", label: "ERASE", isActive: vm.isErasing) {
                vm.isErasing.toggle ()
                vm.isMarking = false
            }
            
            actionButton (icon: "xmark", label: "MARK", isActive: vm.isMarking) {
                vm.isMarking.toggle ()
                vm.isErasing = false
            }
        }
    }
    
    func actionButton (icon: String, label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button (action: action) {
            VStack (spacing: 3) {
                Image (systemName: icon)
                    .font (.system (size: 16))
                Text (label)
                    .font (.system (size: 9, weight: .black, design: .monospaced))
                    .tracking (1)
            }
            .foregroundColor (isActive ? Color (hex: "#3D1208") : Color (hex: "#F5DEB3").opacity (0.7))
            .frame (width: 70, height: 44)
            .background (
                RoundedRectangle (cornerRadius: 10)
                    .fill (isActive ? Color (hex: "#C9A84C") : Color (hex: "#3D1208").opacity (0.4))
                    .overlay (
                        RoundedRectangle (cornerRadius: 10)
                            .stroke (
                                isActive ? Color.clear : Color (hex: "#F5DEB3").opacity (0.12),
                                lineWidth: 1
                            )
                    )
            )
        }
    }
}

// MARK: - Nonogram Grid View
struct NonogramGridView: View {
    @ObservedObject var vm: PuzzleViewModel
    
    var cellSize: CGFloat {
        let maxClueWidth: CGFloat = 60
        let available = UIScreen.main.bounds.width - 32 - maxClueWidth
        return min (available / CGFloat (vm.puzzle.gridSize), 40)
    }
    
    var clueWidth:  CGFloat { cellSize * 1.5 }
    var clueHeight: CGFloat { cellSize * 1.5 }
    
    var body: some View {
        VStack (spacing: 0) {
            // Column clues + corner
            HStack (spacing: 0) {
                Color.clear
                    .frame (width: clueWidth, height: clueHeight)
                
                HStack (spacing: 0) {
                    ForEach (0..<vm.puzzle.gridSize, id: \.self) { col in
                        ColumnClueView (
                            clues: vm.puzzle.colClues[col],
                            isComplete: vm.isColComplete (col),
                            cellSize: cellSize
                        )
                        .frame (width: cellSize)
                    }
                }
            }
            
            // Grid rows with row clues
            ForEach (0..<vm.puzzle.gridSize, id: \.self) { row in
                HStack (spacing: 0) {
                    RowClueView (
                        clues: vm.puzzle.rowClues [row],
                        isComplete: vm.isRowComplete (row),
                        cellHeight: cellSize
                    )
                    .frame (width: clueWidth, height: cellSize)
                    
                    HStack (spacing: 0) {
                        ForEach (0..<vm.puzzle.gridSize, id: \.self) { col in
                            GridCellView (
                                state: vm.grid [row][col],
                                size: cellSize,
                                row: row,
                                col: col
                            )
                            .onTapGesture {
                                withAnimation (.easeInOut (duration: 0.1)) {
                                    vm.tapCell (row: row, col: col)
                                }
                            }
                        }
                    }
                }
            }
        }
        .background (Color (hex: "#F5F0E8"))
        .clipShape (RoundedRectangle (cornerRadius: 12))
        .overlay (
            RoundedRectangle (cornerRadius: 12)
                .stroke (Color (hex: "#C9A84C").opacity (0.5), lineWidth: 1)
        )
        .shadow (color: Color (hex: "#3D1208").opacity (0.5), radius: 12, y: 4)
    }
}

// MARK: - Grid Cell
struct GridCellView: View {
    let state:    CellState
    let size:     CGFloat
    let row:      Int
    let col:      Int
    
    var body: some View {
        ZStack {
            Rectangle ()
                .fill (cellBackground)
                .frame (width: size, height: size)
                .border (Color (hex: "#C9A84C").opacity (0.25), width: 0.5)
            
            switch state {
            case .empty:
                EmptyView ()
            case .filled (let colorName):
                if let color = PictaColors.map[colorName] {
                    Rectangle ()
                        .fill (color)
                        .frame (width: size - 1, height: size - 1)
                }
            case .marked:
                Text ("✕")
                    .font (.system (size: size * 0.45, weight: .bold))
                    .foregroundColor (Color (hex: "#C0392B").opacity (0.7))
            }
        }
    }
    
    var cellBackground: Color {
        let isEven = (row + col) % 2 == 0
        return isEven ? Color (hex: "#F5F0E8") : Color (hex: "#EDE8DF")
    }
}

// MARK: - Row Clue View
struct RowClueView: View {
    let clues:      [ColorClue]
    let isComplete: Bool
    let cellHeight: CGFloat
    
    var body: some View {
        HStack (spacing: 3) {
            Spacer (minLength: 0)
            ForEach (clues) { clue in
                Text ("\(clue.count)")
                    .font (.system (size: min (cellHeight * 0.4, 12), weight: .bold, design: .monospaced))
                    .foregroundColor (isComplete ? clue.color.opacity (0.4) : clue.color)
                    .strikethrough (isComplete)
            }
        }
        .padding (.horizontal, 4)
        .frame (maxHeight: cellHeight)
        .opacity (isComplete ? 0.5 : 1)
    }
}

// MARK: - Column Clue View
struct ColumnClueView: View {
    let clues:      [ColorClue]
    let isComplete: Bool
    let cellSize:   CGFloat
    
    var body: some View {
        VStack (spacing: 2) {
            Spacer (minLength: 0)
            ForEach (clues) { clue in
                Text ("\(clue.count)")
                    .font (.system (size: min (cellSize * 0.4, 11), weight: .bold, design: .monospaced))
                    .foregroundColor (isComplete ? clue.color.opacity (0.4) : clue.color)
                    .strikethrough (isComplete)
            }
        }
        .padding (.vertical, 4)
        .opacity (isComplete ? 0.5 : 1)
    }
}

// MARK: - Color Palette
struct ColorPaletteView: View {
    @ObservedObject var vm: PuzzleViewModel
    
    var body: some View {
        VStack (spacing: 10) {
            Text ("SELECT COLOR")
                .font (.system (size: 10, weight: .black, design: .monospaced))
                .tracking (2)
                .foregroundColor (Color (hex: "#F5DEB3").opacity (0.35))
            
            HStack (spacing: 10) {
                ForEach (vm.availableColors, id: \.0) { colorName, color in
                    colorSwatch (colorName: colorName, color: color)
                }
            }
        }
    }
    
    func colorSwatch (colorName: String, color: Color) -> some View {
        let isSelected = vm.selectedColor == colorName && !vm.isErasing && !vm.isMarking
        
        return Button (action: {
            vm.selectedColor = colorName
            vm.isErasing     = false
            vm.isMarking     = false
        }) {
            ZStack {
                Circle ()
                    .fill (color)
                    .frame (width: isSelected ? 40 : 34, height: isSelected ? 40 : 34)
                    .shadow (color: isSelected ? color.opacity (0.6) : .clear, radius: 8)
                
                if isSelected {
                    Circle ()
                        .stroke (Color (hex: "#F5DEB3"), lineWidth: 2)
                        .frame (width: 40, height: 40)
                }
            }
        }
        .animation (.spring (response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

// MARK: - Celebration View
struct CelebrationView: View {
    let puzzle:    NonogramPuzzle
    let onDismiss: () -> Void
    
    @State private var scale:   CGFloat = 0.5
    @State private var opacity: Double  = 0
    
    var body: some View {
        ZStack {
            Color (hex: "#1A0800").opacity (0.92).ignoresSafeArea ()
            
            VStack (spacing: 24) {
                
                CompletedPuzzlePreview (puzzle: puzzle)
                    .frame (width: 200, height: 200)
                
                VStack (spacing: 8) {
                    Text ("PICTA REVELATA")
                        .font (.system (size: 13, weight: .black, design: .monospaced))
                        .tracking (3)
                        .foregroundColor (Color (hex: "#C9A84C").opacity (0.7))
                    
                    Text (puzzle.title)
                        .font (.system (size: 32, weight: .black, design: .serif))
                        .foregroundStyle (
                            LinearGradient (
                                colors: [Color (hex: "#F5DEB3"), Color (hex: "#C9A84C")],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow (color: Color (hex: "#3D1208").opacity (0.8), radius: 0, x: 1, y: 2)
                    
                    Text ("Puzzle solved")
                        .font (.system (size: 16, weight: .light, design: .serif))
                        .foregroundColor (Color (hex: "#F5DEB3").opacity (0.55))
                        .italic ()
                }
                
                Button (action: onDismiss) {
                    Text ("CONTINUE")
                        .font (.system (size: 16, weight: .black, design: .monospaced))
                        .tracking (3)
                        .foregroundColor (Color (hex: "#3D1208"))
                        .frame (width: 200, height: 50)
                        .background (
                            LinearGradient (
                                colors: [Color (hex: "#F5DEB3"), Color (hex: "#C9A84C")],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .clipShape (RoundedRectangle (cornerRadius: 12))
                        .shadow (color: Color (hex: "#3D1208").opacity (0.4), radius: 10, y: 4)
                }
            }
            .scaleEffect (scale)
            .opacity (opacity)
            .onAppear {
                withAnimation (.spring (response: 0.5, dampingFraction: 0.7)) {
                    scale   = 1
                    opacity = 1
                }
            }
        }
    }
}

// MARK: - Completed Puzzle Preview
struct CompletedPuzzlePreview: View {
    let puzzle: NonogramPuzzle
    
    var body: some View {
        GeometryReader { geo in
            let cellSize = geo.size.width / CGFloat (puzzle.gridSize)
            VStack (spacing: 0) {
                ForEach (0..<puzzle.gridSize, id: \.self) { row in
                    HStack (spacing: 0) {
                        ForEach (0..<puzzle.gridSize, id: \.self) { col in
                            Rectangle ()
                                .fill (cellColor (row: row, col: col))
                                .frame (width: cellSize, height: cellSize)
                        }
                    }
                }
            }
        }
        .clipShape (RoundedRectangle (cornerRadius: 8))
        .overlay (
            RoundedRectangle (cornerRadius: 8)
                .stroke (Color (hex: "#C9A84C").opacity (0.4), lineWidth: 1)
        )
        .shadow (color: Color (hex: "#C9A84C").opacity (0.25), radius: 20)
    }
    
    func cellColor (row: Int, col: Int) -> Color {
        if let colorName = puzzle.solution [row][col], let color = PictaColors.map [colorName] {
            return color
        }
        return Color (hex: "#F5F0E8")
    }
}

// MARK: - Game Over View
struct GameOverView: View {
    let puzzle:    NonogramPuzzle
    let onDismiss: () -> Void
    let onRetry:   () -> Void
    
    @State private var scale:   CGFloat = 0.5
    @State private var opacity: Double  = 0
    
    var body: some View {
        ZStack {
            Color (hex: "#0A0000").opacity (0.94).ignoresSafeArea ()
            
            VStack (spacing: 28) {
                
                VStack (spacing: 12) {
                    HStack (spacing: 8) {
                        ForEach (0..<3, id: \.self) { _ in
                            Image (systemName: "heart.slash.fill")
                                .font (.system (size: 28))
                                .foregroundColor (Color (hex: "#C0392B").opacity (0.7))
                        }
                    }
                    
                    Text ("OCCIDISTI")
                        .font (.system (size: 13, weight: .black, design: .monospaced))
                        .tracking (3)
                        .foregroundColor (Color (hex: "#C0392B").opacity (0.7))
                    
                    Text ("You Perished")
                        .font (.system (size: 32, weight: .black, design: .serif))
                        .foregroundStyle (
                            LinearGradient (
                                colors: [Color (hex: "#F5DEB3"), Color (hex: "#C9A84C")],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow (color: Color (hex: "#3D1208").opacity (0.8), radius: 0, x: 1, y: 2)
                    
                    Text (puzzle.title)
                        .font (.system (size: 16, weight: .light, design: .serif))
                        .foregroundColor (Color (hex: "#F5DEB3").opacity (0.45))
                        .italic ()
                }
                
                VStack (spacing: 12) {
                    Button (action: onRetry) {
                        Text ("TRY AGAIN")
                            .font (.system (size: 16, weight: .black, design: .monospaced))
                            .tracking (3)
                            .foregroundColor (Color (hex: "#3D1208"))
                            .frame (width: 200, height: 50)
                            .background (
                                LinearGradient (
                                    colors: [Color (hex: "#F5DEB3"), Color (hex: "#C9A84C")],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .clipShape (RoundedRectangle (cornerRadius: 12))
                            .shadow (color: Color (hex: "#3D1208").opacity (0.4), radius: 10, y: 4)
                    }
                    
                    Button (action: onDismiss) {
                        Text ("RETREAT")
                            .font (.system (size: 13, weight: .semibold, design: .monospaced))
                            .tracking (2)
                            .foregroundColor (Color (hex: "#F5DEB3").opacity (0.4))
                    }
                }
            }
            .scaleEffect (scale)
            .opacity (opacity)
            .onAppear {
                withAnimation (.spring (response: 0.5, dampingFraction: 0.7)) {
                    scale   = 1
                    opacity = 1
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        PuzzleView (puzzle: GameData.shared.packs[0].puzzles[0])
    }
}
