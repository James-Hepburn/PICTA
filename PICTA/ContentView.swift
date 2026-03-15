import SwiftUI

struct ContentView: View {
    @EnvironmentObject var gameData: GameData
    @EnvironmentObject var progress: PuzzleProgress
    @State private var animateTitle = true
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient
                frescoDamage
                
                VStack (spacing: 0) {
                    Spacer ()
                    titleSection
                    Spacer ()
                    
                    statsRow
                        .padding (.horizontal, 32)
                        .padding (.bottom, 40)
                    
                    NavigationLink (destination: PackSelectionView ()) {
                        beginButton
                    }
                    .padding (.horizontal, 40)
                    .padding (.bottom, 60)
                }
            }
            .ignoresSafeArea ()
        }
    }
    
    // MARK: - Background
    var backgroundGradient: some View {
        ZStack {
            // Base terracotta wall
            LinearGradient (
                colors: [
                    Color (hex: "#8B3A2A"),
                    Color (hex: "#A0442E"),
                    Color (hex: "#7A3020"),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Faded plaster overlay
            LinearGradient (
                colors: [
                    Color (hex: "#D4956A").opacity (0.35),
                    Color.clear,
                    Color (hex: "#C4845A").opacity (0.2),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Pompeii blue wash
            Ellipse ()
                .fill (Color (hex: "#2E5D7A").opacity (0.18))
                .frame (width: 320, height: 400)
                .blur (radius: 80)
        }
    }
    
    // Aged fresco cracks and worn patches
    var frescoDamage: some View {
        ZStack {
            // Top left fade
            LinearGradient (
                colors: [Color (hex: "#5C1F10").opacity (0.5), Color.clear],
                startPoint: .topLeading,
                endPoint: .center
            )
            
            // Bottom right darkening
            LinearGradient (
                colors: [Color.clear, Color (hex: "#3D1208").opacity (0.6)],
                startPoint: .center,
                endPoint: .bottomTrailing
            )
            
            // Plaster seam
            Rectangle ()
                .fill (Color (hex: "#6B2A1A").opacity (0.3))
                .frame (height: 2)
                .blur (radius: 3)
                .frame (maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .padding (.top, -60)
        }
    }
    
    // MARK: - Title
    var titleSection: some View {
        VStack (spacing: 20) {
            // Fresco border row
            HStack (spacing: 0) {
                frescoBorderLine
            }
            .padding (.horizontal, 40)
            .opacity (animateTitle ? 1 : 0)
            
            // Main title
            Text ("PICTA")
                .font (.system (size: 82, weight: .black, design: .serif))
                .foregroundStyle (
                    LinearGradient (
                        colors: [
                            Color (hex: "#F5DEB3"),
                            Color (hex: "#E8C882"),
                            Color (hex: "#C9A84C"),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow (color: Color (hex: "#3D1208").opacity (0.8), radius: 0, x: 2, y: 3)
                .shadow (color: Color (hex: "#3D1208").opacity (0.4), radius: 8, x: 0, y: 4)
                .scaleEffect (animateTitle ? 1 : 0.88)
                .opacity (animateTitle ? 1 : 0)
            
            // Laurel divider
            HStack (spacing: 8) {
                Rectangle ()
                    .fill (Color (hex: "#C9A84C").opacity (0.5))
                    .frame (height: 1)
                Image (systemName: "laurel.leading")
                    .font (.system (size: 14))
                    .foregroundColor (Color (hex: "#C9A84C").opacity (0.7))
                Image (systemName: "laurel.trailing")
                    .font (.system (size: 14))
                    .foregroundColor (Color (hex: "#C9A84C").opacity (0.7))
                Rectangle ()
                    .fill (Color (hex: "#C9A84C").opacity (0.5))
                    .frame (height: 1)
            }
            .padding (.horizontal, 50)
            .opacity (animateTitle ? 1 : 0)
            
            // Subtitle
            Text ("ANCIENT ROME NONOGRAM PUZZLES")
                .font (.system (size: 11, weight: .bold, design: .monospaced))
                .foregroundColor (Color (hex: "#F5DEB3").opacity (0.6))
                .tracking (5)
                .opacity (animateTitle ? 1 : 0)
        }
        .animation (.easeOut (duration: 1.4), value: animateTitle)
    }
    
    // MARK: - Stats
    var statsRow: some View {
        let totalPuzzles   = gameData.packs.reduce (0) { $0 + $1.puzzles.count }
        let completedCount = progress.completedPuzzles.count
        
        return HStack (spacing: 0) {
            statItem (value: "\(gameData.packs.count)", label: "PACKS")
            statDivider
            statItem (value: "\(totalPuzzles)", label: "PUZZLES")
            statDivider
            statItem (value: "\(completedCount)", label: "SOLVED")
        }
        .padding (.vertical, 18)
        .background (
            RoundedRectangle (cornerRadius: 12)
                .fill (Color (hex: "#3D1208").opacity (0.45))
                .overlay (
                    RoundedRectangle (cornerRadius: 12)
                        .stroke (Color (hex: "#C9A84C").opacity (0.3), lineWidth: 1)
                )
        )
        .opacity (animateTitle ? 1 : 0)
        .animation (.easeOut (duration: 1.4).delay (0.4), value: animateTitle)
    }
    
    var statDivider: some View {
        Rectangle ()
            .fill (Color (hex: "#C9A84C").opacity (0.25))
            .frame (width: 1, height: 30)
    }
    
    func statItem (value: String, label: String) -> some View {
        VStack (spacing: 4) {
            Text (value)
                .font (.system (size: 26, weight: .bold, design: .serif))
                .foregroundColor (Color (hex: "#F5DEB3"))
            Text (label)
                .font (.system (size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor (Color (hex: "#F5DEB3").opacity (0.45))
                .tracking (2)
        }
        .frame (maxWidth: .infinity)
    }
    
    // MARK: - Begin Button
    var beginButton: some View {
        HStack (spacing: 12) {
            Image (systemName: "play.fill")
                .font (.system (size: 15, weight: .bold))
            Text ("BEGIN")
                .font (.system (size: 18, weight: .black, design: .monospaced))
                .tracking (5)
        }
        .foregroundColor (Color (hex: "#3D1208"))
        .frame (maxWidth: .infinity)
        .frame (height: 58)
        .background (
            LinearGradient (
                colors: [
                    Color (hex: "#F5DEB3"),
                    Color (hex: "#C9A84C"),
                    Color (hex: "#A07830"),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape (RoundedRectangle (cornerRadius: 12))
        .shadow (color: Color (hex: "#3D1208").opacity (0.5), radius: 12, x: 0, y: 5)
        .opacity (animateTitle ? 1 : 0)
        .animation (.easeOut (duration: 1.4).delay (0.6), value: animateTitle)
    }
    
    // MARK: - Helpers
    var frescoBorderLine: some View {
        Rectangle ()
            .fill (Color (hex: "#C9A84C").opacity (0.4))
            .frame (height: 1)
    }
}

#Preview {
    ContentView ()
        .environmentObject (GameData.shared)
        .environmentObject (PuzzleProgress.shared)
        .preferredColorScheme (.dark)
}
