import SwiftUI
import StoreKit

// MARK: - Puzzle Screen
/// Holds the player's place in a pack so they can move straight to the next level.
struct PuzzleScreen: View {
    @State private var puzzles: [NonogramPuzzle] // kept, so a daily mosaic open at midnight is not swapped for the next one
    @State private var index: Int

    init (puzzles: [NonogramPuzzle], index: Int) {
        _puzzles = State (initialValue: puzzles)
        _index = State (initialValue: index)
    }

    var body: some View {
        let puzzle = puzzles[index]
        PuzzleView (
            puzzle: puzzle,
            heading: puzzle.packID == "daily" ? "Daily mosaic" : "Level \(index + 1)",
            onNext: index + 1 < puzzles.count ? { index += 1 } : nil)
            .id (puzzle.id)
    }
}

// MARK: - Puzzle View
struct PuzzleView: View {
    let heading: String
    let onNext: (() -> Void)?

    @StateObject private var vm: PuzzleViewModel
    @EnvironmentObject private var progress: PuzzleProgress
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppSettings.relaxed) private var relaxed = false
    @AppStorage(AppSettings.colorLetters) private var letters = false
    @AppStorage(AppSettings.seenHowTo) private var seenHowTo = false
    @State private var showHowTo = false
    @State private var showSettings = false
    @State private var confirmRestart = false
    @State private var camera = BoardCamera ()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init (puzzle: NonogramPuzzle, heading: String, onNext: (() -> Void)?) {
        self.heading = heading
        self.onNext = onNext
        _vm = StateObject (wrappedValue: PuzzleViewModel (puzzle: puzzle))
    }

    private var isPaused: Bool {
        scenePhase != .active || showHowTo || showSettings || confirmRestart || !vm.isPlaying
    }

    var body: some View {
        ZStack {
            FrescoBackground ()

            VStack (spacing: 8) {
                header
                GeometryReader { geo in
                    // Side by side when the space is wide, as on an iPad in landscape.
                    let wide = geo.size.width > geo.size.height * 1.15
                    let layout = wide ? AnyLayout (HStackLayout (spacing: 20)) : AnyLayout (VStackLayout (spacing: 14))
                    layout {
                        BoardView (vm: vm, camera: $camera)
                        tools
                            .frame (maxWidth: wide ? 250 : 560)
                    }
                }
            }
            .padding (.horizontal, 12)
            .padding (.bottom, 10)
            .accessibilityHidden (!vm.isPlaying)

            if vm.isSolved {
                CelebrationView (vm: vm, onNext: onNext, onDismiss: { dismiss () })
                    .transition (.opacity.animation (.easeIn (duration: 0.4).delay (0.35)))
            } else if vm.isGameOver {
                GameOverView (onRetry: vm.restart, onDismiss: { dismiss () })
                    .transition (.opacity.animation (.easeIn (duration: 0.3).delay (0.35)))
            }
        }
        .animation (.default, value: vm.isSolved)
        .animation (.default, value: vm.isGameOver)
        .toolbar (.hidden, for: .navigationBar)
        .sheet (isPresented: $showHowTo) { HowToPlayView () }
        .sheet (isPresented: $showSettings) { SettingsView () }
        .confirmationDialog ("Restart this level?", isPresented: $confirmRestart, titleVisibility: .visible) {
            Button ("Restart", role: .destructive, action: vm.restart)
        } message: {
            Text ("You'll lose the tiles you have placed.")
        }
        .task (id: isPaused) {
            while !isPaused, !Task.isCancelled {
                try? await Task.sleep (for: .seconds (1))
                if !Task.isCancelled { vm.tick () }
            }
        }
        .onChange (of: scenePhase) { _, phase in
            if phase != .active { vm.save () }
        }
        .onAppear {
            if !seenHowTo {
                seenHowTo = true
                showHowTo = progress.completedPuzzles.isEmpty
            }
        }
        .onDisappear (perform: vm.save)
    }

    // MARK: Header
    private var header: some View {
        HStack {
            Button ("Back", systemImage: "chevron.left") { dismiss () }
                .labelStyle (.iconOnly)
                .frame (width: 44, height: 44)
            Spacer ()
            VStack (spacing: 3) {
                Text (heading)
                    .font (.system (.headline, design: .serif))
                    .foregroundStyle (Theme.parchment)
                HStack (spacing: 12) {
                    Label (vm.timeString, systemImage: "clock")
                        .monospacedDigit ()
                        .foregroundStyle (Theme.parchment.opacity (0.85))
                    if !relaxed { hearts }
                }
                .font (.caption)
            }
            Spacer ()
            Menu {
                Button ("How to play", systemImage: "questionmark.circle") { showHowTo = true }
                Button ("Settings", systemImage: "gearshape") { showSettings = true }
                Button ("Restart level", systemImage: "arrow.counterclockwise", role: .destructive) { confirmRestart = true }
            } label: {
                Image (systemName: "ellipsis.circle")
                    .frame (width: 44, height: 44)
            }
            .accessibilityLabel ("Menu")
        }
        .font (.title3.weight (.semibold))
        .foregroundStyle (Theme.gold)
    }

    private var hearts: some View {
        HStack (spacing: 3) {
            ForEach (0..<PuzzleViewModel.maxLives, id: \.self) { i in
                Image (systemName: i < vm.lives ? "heart.fill" : "heart")
                    .foregroundStyle (i < vm.lives ? Theme.crimson : Theme.parchment.opacity (0.45))
            }
        }
        .accessibilityElement ()
        .accessibilityLabel ("\(vm.lives) lives left")
        .accessibilityIdentifier ("lives")
    }

    // MARK: Tools
    private var tools: some View {
        VStack (spacing: 14) {
            LazyVGrid (columns: [GridItem (.adaptive (minimum: 48, maximum: 56), spacing: 8)], spacing: 8) {
                ForEach (vm.puzzle.colors, id: \.self, content: swatch)
            }
            .frame (maxWidth: CGFloat (vm.puzzle.colors.count) * 64)

            HStack (spacing: 12) {
                toolButton ("Mark blank", icon: "xmark", isOn: vm.tool == .mark) { vm.tool = .mark }
                    .accessibilityIdentifier ("mark")
                toolButton ("Hint (\(vm.hintsLeft))", icon: "lightbulb.fill", isOn: false) { vm.useHint () }
                    .disabled (vm.hintsLeft == 0)
                    .opacity (vm.hintsLeft == 0 ? 0.45 : 1)
                    .accessibilityIdentifier ("hint")
                if camera.canZoom {
                    toolButton (camera.isZoomed ? "Zoom out" : "Zoom in", icon: camera.isZoomed ? "minus.magnifyingglass" : "plus.magnifyingglass", isOn: false) {
                        withAnimation (reduceMotion ? nil : .snappy) { camera.toggle (gridSize: vm.puzzle.gridSize) }
                    }
                    .labelStyle (.iconOnly)
                    .frame (width: 54)
                    .accessibilityIdentifier ("zoom")
                }
            }
        }
        .padding (14)
        .panel ()
    }

    private func swatch (_ key: Character) -> some View {
        let isOn = vm.tool == .paint (key)
        let isDone = vm.remaining (key) == 0
        return Button { vm.tool = .paint (key) } label: {
            RoundedRectangle (cornerRadius: 10)
                .fill (Palette.color (key).gradient)
                .overlay {
                    if isDone {
                        Image (systemName: "checkmark").font (.headline)
                    } else if letters, let letter = vm.puzzle.letter (for: key) {
                        Text (letter).font (.system (.title3, design: .rounded, weight: .bold))
                    }
                }
                .foregroundStyle (Palette.ink (on: key))
                .opacity (isDone ? 0.45 : 1)
                .padding (4)
                .overlay (RoundedRectangle (cornerRadius: 13).stroke (isOn ? Theme.parchment : .clear, lineWidth: 3))
                .frame (height: 50)
        }
        .buttonStyle (.plain)
        .accessibilityLabel (Palette.name (key) + (isDone ? ", finished" : ""))
        .accessibilityAddTraits (isOn ? .isSelected : [])
        .accessibilityIdentifier ("color_\(key)")
    }

    private func toolButton (_ title: String, icon: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button (action: action) {
            Label (title, systemImage: icon)
                .font (.system (.subheadline, design: .serif, weight: .bold))
                .lineLimit (1)
                .minimumScaleFactor (0.7)
                .foregroundStyle (isOn ? Theme.umber : Theme.parchment)
                .frame (maxWidth: .infinity, minHeight: 46)
                .background (isOn ? Theme.gold : Theme.board.opacity (0.7), in: RoundedRectangle (cornerRadius: 10))
                .overlay (RoundedRectangle (cornerRadius: 10).stroke (Theme.gold.opacity (0.35)))
        }
        .buttonStyle (.plain)
        .accessibilityAddTraits (isOn ? .isSelected : [])
    }
}

// MARK: - Celebration
struct CelebrationView: View {
    @ObservedObject var vm: PuzzleViewModel
    let onNext: (() -> Void)?
    let onDismiss: () -> Void

    @EnvironmentObject private var progress: PuzzleProgress
    @Environment(\.requestReview) private var requestReview
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reveal = 0.0
    @State private var shareImage: Image?

    var body: some View {
        ZStack {
            Theme.board.ignoresSafeArea ()
            GeometryReader { geo in
                ScrollView {
                    VStack (spacing: 18) {
                        MosaicView (puzzle: vm.puzzle, reveal: reveal)
                            .frame (maxWidth: min (300, geo.size.height * 0.4))
                            .clipShape (RoundedRectangle (cornerRadius: 10))
                            .padding (7)
                            .overlay (RoundedRectangle (cornerRadius: 15).stroke (Theme.gold, lineWidth: 2))

                        VStack (spacing: 8) {
                            Text (vm.puzzle.title)
                                .font (.system (.largeTitle, design: .serif, weight: .black))
                                .foregroundStyle (Theme.goldGradient)
                                .multilineTextAlignment (.center)
                                .accessibilityIdentifier ("solvedTitle")
                            StarRow (stars: vm.stars, size: 24)
                            Text ("Solved in \(vm.timeString)")
                                .font (.subheadline.monospacedDigit ())
                                .foregroundStyle (Theme.parchment.opacity (0.85))
                        }

                        ForEach (vm.newAchievements) { achievement in
                            Label {
                                Text ("Achievement: \(achievement.title)")
                            } icon: {
                                Image (systemName: achievement.icon)
                            }
                            .font (.system (.subheadline, design: .serif, weight: .bold))
                            .foregroundStyle (Theme.gold)
                            .accessibilityIdentifier ("newAchievement")
                        }

                        Text (vm.puzzle.fact)
                            .font (.system (.body, design: .serif))
                            .foregroundStyle (Theme.parchment)
                            .multilineTextAlignment (.center)
                            .padding (14)
                            .frame (maxWidth: .infinity)
                            .panel ()

                        VStack (spacing: 10) {
                            if let onNext {
                                Button ("Next level", action: onNext).buttonStyle (GoldButtonStyle ())
                                    .accessibilityIdentifier ("next")
                            }
                            if let shareImage {
                                ShareLink (item: shareImage, preview: SharePreview (vm.puzzle.title, image: shareImage)) {
                                    Label ("Share mosaic", systemImage: "square.and.arrow.up")
                                }
                                .buttonStyle (QuietButtonStyle ())
                            }
                            Button ("Done", action: onDismiss).buttonStyle (QuietButtonStyle ())
                        }
                    }
                    .padding (24)
                    .frame (maxWidth: 440)
                    .frame (maxWidth: .infinity, minHeight: geo.size.height)
                }
                .scrollBounceBehavior (.basedOnSize)
            }
        }
        .task {
            let renderer = ImageRenderer (content: MosaicView (puzzle: vm.puzzle).frame (width: 600, height: 600).padding (24).background (Theme.board))
            renderer.scale = 2
            shareImage = renderer.uiImage.map (Image.init (uiImage:))

            if reduceMotion {
                reveal = 1
            } else {
                for step in 1...24 {
                    try? await Task.sleep (for: .milliseconds (35))
                    reveal = Double (step) / 24
                }
            }
            // Ask only after a clean win, at a few milestones. iOS limits how often it appears.
            if vm.stars == 3, [5, 20, 50].contains (progress.completedPuzzles.count) {
                try? await Task.sleep (for: .seconds (1.5))
                if !Task.isCancelled { requestReview () }
            }
        }
    }
}

// MARK: - Game Over
struct GameOverView: View {
    let onRetry: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Theme.board.ignoresSafeArea ()
            VStack (spacing: 24) {
                Image (systemName: "heart.slash.fill")
                    .font (.system (size: 52))
                    .foregroundStyle (Theme.crimson)
                VStack (spacing: 8) {
                    Text ("Out of lives")
                        .font (.system (.largeTitle, design: .serif, weight: .black))
                        .foregroundStyle (Theme.goldGradient)
                    Text ("Prefer to play without lives? Turn on Relaxed mode in Settings.")
                        .font (.subheadline)
                        .foregroundStyle (Theme.parchment.opacity (0.85))
                        .multilineTextAlignment (.center)
                }
                VStack (spacing: 10) {
                    Button ("Try again", action: onRetry).buttonStyle (GoldButtonStyle ())
                        .accessibilityIdentifier ("retry")
                    Button ("Leave", action: onDismiss).buttonStyle (QuietButtonStyle ())
                }
            }
            .padding (32)
            .frame (maxWidth: 420)
        }
    }
}
