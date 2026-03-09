import SwiftUI

struct PackSelectionView: View {
    @EnvironmentObject var gameData: GameData
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            background
            
            VStack (spacing: 0) {
                header
                
                ScrollView {
                    LazyVGrid (columns: [
                        GridItem (.flexible (), spacing: 16),
                        GridItem (.flexible (), spacing: 16)
                    ], spacing: 16) {
                        ForEach (gameData.packs) { pack in
                            NavigationLink (destination: LevelSelectionView (pack: pack)) {
                                PackCard (pack: pack)
                            }
                            .buttonStyle (PlainButtonStyle ())
                        }
                    }
                    .padding (.horizontal, 20)
                    .padding (.top, 20)
                    .padding (.bottom, 40)
                }
            }
        }
        .navigationBarHidden (true)
    }
    
    // MARK: - Background
    var background: some View {
        ZStack {
            // Base terracotta — matches ContentView
            LinearGradient (
                colors: [
                    Color (hex: "#8B3A2A"),
                    Color (hex: "#A0442E"),
                    Color (hex: "#7A3020"),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Plaster overlay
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
                Text ("PUZZLE PACKS")
                    .font (.system (size: 14, weight: .black, design: .monospaced))
                    .tracking (3)
                    .foregroundColor (Color (hex: "#F5DEB3"))
                Text ("Choose your theme")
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
}

// MARK: - Pack Card
struct PackCard: View {
    let pack: NonogramPack
    @State private var appear = false
    
    var body: some View {
        VStack (alignment: .leading, spacing: 0) {
            cardTop
            cardBottom
        }
        .clipShape (RoundedRectangle (cornerRadius: 12))
        .overlay (
            RoundedRectangle (cornerRadius: 12)
                .stroke (Color (hex: "#C9A84C").opacity (0.25), lineWidth: 1)
        )
        .shadow (color: Color (hex: "#3D1208").opacity (0.4), radius: 10, x: 0, y: 4)
        .scaleEffect (appear ? 1 : 0.92)
        .opacity (appear ? 1 : 0)
        .onAppear {
            withAnimation (.spring (response: 0.5, dampingFraction: 0.8)) {
                appear = true
            }
        }
    }
    
    // Top banner with icon
    var cardTop: some View {
        ZStack {
            // Pack's own gradient
            LinearGradient (
                colors: pack.backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Fresco plaster wash over it
            Color (hex: "#A0442E").opacity (0.15)
            
            // Worn edge vignette
            LinearGradient (
                colors: [Color (hex: "#3D1208").opacity (0.3), Color.clear, Color (hex: "#3D1208").opacity (0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            VStack (spacing: 10) {
                Image (systemName: pack.icon)
                    .font (.system (size: 34, weight: .bold))
                    .foregroundStyle (
                        LinearGradient (
                            colors: [pack.accentColor, pack.accentColor.opacity (0.6)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow (color: pack.accentColor.opacity (0.4), radius: 8)
            }
        }
        .frame (height: 120)
    }
    
    // Bottom info
    var cardBottom: some View {
        VStack (alignment: .leading, spacing: 6) {
            Text (pack.title)
                .font (.system (size: 14, weight: .bold, design: .serif))
                .foregroundColor (Color (hex: "#F5DEB3"))
                .lineLimit (1)
            
            progressBar
                .padding (.top, 2)
        }
        .padding (12)
        .background (Color (hex: "#3D1208").opacity (0.7))
    }
    
    var progressBar: some View {
        VStack (alignment: .leading, spacing: 4) {
            HStack {
                Text ("\(pack.completedCount)/\(pack.puzzles.count)")
                    .font (.system (size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor (Color (hex: "#C9A84C"))
                Spacer ()
                if pack.completedCount == pack.puzzles.count && pack.puzzles.count > 0 {
                    Text ("COMPLETE")
                        .font (.system (size: 9, weight: .black, design: .monospaced))
                        .foregroundColor (Color (hex: "#C9A84C"))
                        .tracking (1)
                }
            }
            
            GeometryReader { geo in
                ZStack (alignment: .leading) {
                    RoundedRectangle (cornerRadius: 2)
                        .fill (Color (hex: "#F5DEB3").opacity (0.1))
                        .frame (height: 4)
                    RoundedRectangle (cornerRadius: 2)
                        .fill (Color (hex: "#C9A84C"))
                        .frame (width: geo.size.width * pack.progress, height: 4)
                }
            }
            .frame (height: 4)
        }
    }
}

#Preview {
    NavigationStack {
        PackSelectionView ()
            .environmentObject (GameData.shared)
            .environmentObject (PuzzleProgress.shared)
            .preferredColorScheme (.dark)
    }
}
