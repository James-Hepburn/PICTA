import SwiftUI

struct LoadingView: View {
    @State private var logoScale: Double = 0.6
    @State private var logoOpacity: Double = 0.0
    @State private var glowPulse: Bool = false
    @State private var subtitleOpacity: Double = 0.0
    @State private var subtitleOffset: Double = 12.0
    @State private var progressWidth: Double = 0.0
    @State private var progressOpacity: Double = 0.0
    @State private var screenFadeOut: Double = 0.0

    var onComplete: () -> Void

    var body: some View {
        ZStack {
            background

            VStack (spacing: 0) {
                Spacer ()

                titleLogo

                Text ("REVEAL ANCIENT ROMAN ART")
                    .font (.system (size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor (Color (hex: "#F5DEB3").opacity (0.55))
                    .tracking (5)
                    .opacity (subtitleOpacity)
                    .offset (y: subtitleOffset)
                    .padding (.top, 14)

                Spacer ()

                progressBar
                    .padding (.horizontal, 60)
                    .padding (.bottom, 80)
                    .opacity (progressOpacity)
            }

            Color (hex: "#3D1208")
                .opacity (screenFadeOut)
                .ignoresSafeArea ()
                .allowsHitTesting (false)
        }
        .ignoresSafeArea ()
        .onAppear { runSequence () }
    }

    // MARK: - Background

    var background: some View {
        ZStack {
            LinearGradient (
                colors: [
                    Color (hex: "#5A2010"),
                    Color (hex: "#7A3020"),
                    Color (hex: "#4A1A08"),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Ellipse ()
                .fill (Color (hex: "#2E5D7A").opacity (0.12))
                .frame (width: 360, height: 480)
                .blur (radius: 90)
        }
        .ignoresSafeArea ()
    }

    // MARK: - Title Logo

    var titleLogo: some View {
        ZStack {
            Text ("PICTA")
                .font (.system (size: 88, weight: .black, design: .serif))
                .foregroundColor (Color (hex: "#E8C882"))
                .blur (radius: glowPulse ? 18 : 28)
                .opacity (logoOpacity * (glowPulse ? 0.45 : 0.25))
                .animation (.easeInOut (duration: 1.8).repeatForever (autoreverses: true), value: glowPulse)

            Text ("PICTA")
                .font (.system (size: 88, weight: .black, design: .serif))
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
                .shadow (color: Color (hex: "#3D1208").opacity (0.9), radius: 0, x: 2, y: 3)
                .shadow (color: Color (hex: "#3D1208").opacity (0.5), radius: 10, x: 0, y: 5)
        }
        .scaleEffect (logoScale)
        .opacity (logoOpacity)
    }

    // MARK: - Progress Bar

    var progressBar: some View {
        VStack (spacing: 8) {
            GeometryReader { geo in
                ZStack (alignment: .leading) {
                    RoundedRectangle (cornerRadius: 2)
                        .fill (Color(hex: "#F5DEB3").opacity (0.08))
                        .frame (height: 3)
                        .overlay (
                            RoundedRectangle (cornerRadius: 2)
                                .stroke (Color (hex: "#C9A84C").opacity (0.15), lineWidth: 0.5)
                        )
                    RoundedRectangle (cornerRadius: 2)
                        .fill (
                            LinearGradient (
                                colors: [Color (hex: "#C9A84C"), Color (hex: "#F5DEB3")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame (width: geo.size.width * progressWidth, height: 3)
                        .shadow (color: Color (hex: "#C9A84C").opacity (0.6), radius: 4)
                }
            }
            .frame (height: 3)

            Text ("LOADING...")
                .font (.system (size: 9, weight: .bold, design: .monospaced))
                .foregroundColor (Color (hex: "#F5DEB3").opacity (0.3))
                .tracking (4)
        }
    }

    // MARK: - Animation Sequence

    func runSequence () {
        DispatchQueue.main.asyncAfter (deadline: .now () + 0.7) {
            withAnimation (.spring (response: 0.8, dampingFraction: 0.65)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            glowPulse = true
        }

        DispatchQueue.main.asyncAfter (deadline: .now () + 1.2) {
            withAnimation (.easeOut (duration: 0.5)) {
                progressOpacity = 1.0
                subtitleOpacity = 1.0
                subtitleOffset = 0.0
            }
        }

        DispatchQueue.main.asyncAfter (deadline: .now () + 1.4) {
            withAnimation (.easeInOut (duration: 1.4)) {
                progressWidth = 1.0
            }
        }

        DispatchQueue.main.asyncAfter (deadline: .now () + 3.0) {
            withAnimation (.easeIn (duration: 0.45)) {
                screenFadeOut = 1.0
            }
            DispatchQueue.main.asyncAfter (deadline: .now () + 0.45) {
                onComplete ()
            }
        }
    }
}

#Preview {
    LoadingView (onComplete: {})
        .preferredColorScheme (.dark)
}
