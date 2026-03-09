import SwiftUI

struct LevelSelectionView: View {
    let pack: NonogramPack
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var progress: PuzzleProgress
    
    let columns = [
        GridItem (.flexible ()),
        GridItem (.flexible ()),
        GridItem (.flexible ()),
        GridItem (.flexible ())
    ]
    
    var body: some View {
        ZStack {
            background
            
            VStack (spacing: 0) {
                header
                
                ScrollView {
                    VStack (spacing: 24) {
                        packBanner
                            .padding (.horizontal, 20)
                            .padding (.top, 20)
                        
                        LazyVGrid (columns: columns, spacing: 12) {
                            ForEach (Array (pack.puzzles.enumerated ()), id: \.element.id) { index, puzzle in
                                NavigationLink (destination: PuzzleView (puzzle: puzzle)) {
                                    LevelCell (
                                        puzzle: puzzle,
                                        index: index,
                                        isCompleted: progress.isCompleted (puzzle.id)
                                    )
                                }
                                .buttonStyle (PlainButtonStyle ())
                            }
                        }
                        .padding (.horizontal, 20)
                        .padding (.bottom, 40)
                    }
                }
            }
        }
        .navigationBarHidden (true)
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
            
            // Plaster wash
            LinearGradient (
                colors: [
                    Color (hex: "#D4956A").opacity (0.3),
                    Color.clear,
                    Color (hex: "#C4845A").opacity (0.15),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Corner darkenings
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
    var header: some View {
        HStack {
            Button (action: { dismiss () }) {
                Image (systemName: "chevron.left")
                    .font (.system (size: 18, weight: .semibold))
                    .foregroundColor (Color (hex: "#C9A84C"))
                    .frame (width: 44, height: 44)
            }
            
            Spacer ()
            
            VStack (spacing: 3) {
                Text (pack.title.uppercased ())
                    .font (.system (size: 13, weight: .black, design: .monospaced))
                    .tracking (3)
                    .foregroundColor (Color (hex: "#F5DEB3"))
                Text ("Select a puzzle")
                    .font (.system (size: 12, weight: .light, design: .serif))
                    .foregroundColor (Color (hex: "#F5DEB3").opacity (0.5))
                    .italic ()
            }
            
            Spacer ()
            Color.clear.frame (width: 44, height: 44)
        }
        .padding (.horizontal, 12)
        .padding (.top, 60)
        .padding (.bottom, 12)
    }
    
    // MARK: - Pack Banner
    var packBanner: some View {
        HStack (spacing: 16) {
            Image (systemName: pack.icon)
                .font (.system (size: 28, weight: .bold))
                .foregroundColor (Color (hex: "#C9A84C"))
            
            VStack (alignment: .leading, spacing: 6) {
                HStack (spacing: 8) {
                    GeometryReader { geo in
                        ZStack (alignment: .leading) {
                            Capsule ()
                                .fill (Color (hex: "#F5DEB3").opacity (0.1))
                                .frame (height: 6)
                            Capsule ()
                                .fill (Color (hex: "#C9A84C"))
                                .frame (width: geo.size.width * pack.progress, height: 6)
                        }
                    }
                    .frame (height: 6)
                    
                    Text ("\(pack.completedCount)/\(pack.puzzles.count)")
                        .font (.system (size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor (Color (hex: "#C9A84C"))
                        .fixedSize ()
                }
            }
        }
        .padding (16)
        .background (Color (hex: "#3D1208").opacity (0.4))
        .clipShape (RoundedRectangle (cornerRadius: 12))
        .overlay (
            RoundedRectangle (cornerRadius: 12)
                .stroke (Color (hex: "#C9A84C").opacity (0.25), lineWidth: 1)
        )
    }
}

// MARK: - Level Cell
struct LevelCell: View {
    let puzzle: NonogramPuzzle
    let index: Int
    let isCompleted: Bool
    
    @State private var appear = false
    
    var body: some View {
        ZStack {
            RoundedRectangle (cornerRadius: 10)
                .fill (isCompleted
                    ? Color (hex: "#C9A84C").opacity (0.2)
                    : Color (hex: "#3D1208").opacity (0.4)
                )
                .overlay (
                    RoundedRectangle (cornerRadius: 10)
                        .stroke (
                            isCompleted
                                ? Color (hex: "#C9A84C").opacity (0.6)
                                : Color (hex: "#F5DEB3").opacity (0.12),
                            lineWidth: 1
                        )
                )
            
            VStack (spacing: 6) {
                // Number or checkmark
                ZStack {
                    Circle ()
                        .fill (isCompleted
                            ? Color (hex: "#C9A84C")
                            : Color (hex: "#F5DEB3").opacity (0.1)
                        )
                        .frame (width: 32, height: 32)
                    
                    if isCompleted {
                        Image (systemName: "checkmark")
                            .font (.system (size: 14, weight: .black))
                            .foregroundColor (Color (hex: "#3D1208"))
                    } else {
                        Text ("\(index + 1)")
                            .font (.system (size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor (Color (hex: "#F5DEB3"))
                    }
                }
                
                // Grid size
                Text ("\(puzzle.gridSize)×\(puzzle.gridSize)")
                    .font (.system (size: 10, weight: .regular, design: .monospaced))
                    .foregroundColor (Color (hex: "#F5DEB3").opacity (0.35))
                
                // Title
                Text (puzzle.title)
                    .font (.system (size: 11, weight: .semibold, design: .serif))
                    .foregroundColor (isCompleted
                        ? Color (hex: "#C9A84C")
                        : Color (hex: "#F5DEB3").opacity (0.75)
                    )
                    .lineLimit (1)
                    .minimumScaleFactor (0.7)
            }
            .padding (.vertical, 12)
        }
        .aspectRatio (0.85, contentMode: .fit)
        .scaleEffect (appear ? 1 : 0.8)
        .opacity (appear ? 1 : 0)
        .onAppear {
            withAnimation (.spring (response: 0.4, dampingFraction: 0.7).delay (Double (index) * 0.05)) {
                appear = true
            }
        }
    }
}

#Preview {
    NavigationStack {
        LevelSelectionView (pack: GameData.shared.packs [0])
            .environmentObject (PuzzleProgress.shared)
            .preferredColorScheme (.dark)
    }
}
