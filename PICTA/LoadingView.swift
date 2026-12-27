import SwiftUI

/// A short title card. Tap to skip it.
struct LoadingView: View {
    let onComplete: () -> Void
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            FrescoBackground ()
            VStack (spacing: 18) {
                Meander ().frame (width: 230)
                Text ("PICTA")
                    .font (.system (size: 80, weight: .black, design: .serif))
                    .foregroundStyle (Theme.goldGradient)
                    .shadow (color: Theme.umber, radius: 0, x: 2, y: 3)
                Meander ().frame (width: 230).scaleEffect (y: -1)
            }
            .scaleEffect (shown || reduceMotion ? 1 : 0.85)
            .opacity (shown ? 1 : 0)
        }
        .contentShape (Rectangle ())
        .onTapGesture (perform: onComplete)
        .task {
            withAnimation (.spring (response: 0.6, dampingFraction: 0.7)) { shown = true }
            try? await Task.sleep (for: .seconds (1.1))
            if !Task.isCancelled { onComplete () }
        }
    }
}
