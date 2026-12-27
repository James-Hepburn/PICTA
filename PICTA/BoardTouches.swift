import SwiftUI

/// One finger paints. Two fingers zoom and move the board, as does one finger dragged on the clues.
/// SwiftUI's gestures would let the first finger of a pinch paint a cell and cost a life,
/// so this waits a moment for a second finger before a touch counts.
struct BoardTouches: UIViewRepresentable {
    let waitsForSecondFinger: Bool
    let canPan: (CGPoint) -> Bool
    let anchor: (CGPoint) -> CGPoint // from screen to cells
    let zoom: () -> CGFloat
    let onStrokeStart: (CGPoint) -> Bool // false if the touch missed the grid
    let onStroke: (CGPoint) -> Void
    let onStrokeEnd: () -> Void
    let onCamera: (_ anchor: CGPoint, _ point: CGPoint, _ zoom: CGFloat) -> Void
    let onCameraEnd: () -> Void

    func makeUIView (context: Context) -> TouchView {
        let view = TouchView (actions: self)
        view.isMultipleTouchEnabled = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView (_ view: TouchView, context: Context) { view.actions = self }

    final class TouchView: UIView {
        private enum Mode: Equatable {
            case idle
            case waiting (CGPoint) // one finger down, not yet painting
            case painting
            case moving (anchor: CGPoint, zoom: CGFloat, spread: CGFloat)
            case done // ignore what is left of this touch
        }

        var actions: BoardTouches
        private var mode = Mode.idle
        private var fingers: [UITouch] = []
        private var timer: Timer?
        private static let wait = 0.09
        private static let slop: CGFloat = 7

        init (actions: BoardTouches) {
            self.actions = actions
            super.init (frame: .zero)
        }

        /// Cleaning up on the main actor, the compiler's default here, crashed in tests on iOS 26.3.
        nonisolated deinit {}

        required init? (coder: NSCoder) { fatalError ("not used") }

        // MARK: Touches
        override func touchesBegan (_ touches: Set<UITouch>, with event: UIEvent?) {
            fingers += touches.filter { !fingers.contains ($0) }
            if fingers.count == 1 {
                let point = fingers[0].location (in: self)
                if actions.canPan (point) {
                    startMoving ()
                } else if actions.waitsForSecondFinger {
                    mode = .waiting (point)
                    timer = Timer.scheduledTimer (withTimeInterval: Self.wait, repeats: false) { [weak self] _ in
                        MainActor.assumeIsolated { self?.startPainting () }
                    }
                } else {
                    mode = .waiting (point)
                    startPainting ()
                }
            } else if fingers.count == 2, actions.waitsForSecondFinger {
                if mode == .painting { actions.onStrokeEnd () }
                startMoving ()
            }
        }

        override func touchesMoved (_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let first = fingers.first else { return }
            let point = first.location (in: self)
            if case .waiting (let start) = mode, hypot (point.x - start.x, point.y - start.y) > Self.slop { startPainting () }
            switch mode {
            case .painting:
                actions.onStroke (point)
            case .moving (let anchor, let zoom, let spread):
                actions.onCamera (anchor, middle, spread > 0 ? zoom * self.spread / spread : zoom)
            default:
                break
            }
        }

        override func touchesEnded (_ touches: Set<UITouch>, with event: UIEvent?) {
            if case .waiting = mode { startPainting () } // a quick tap
            lift (touches)
        }

        override func touchesCancelled (_ touches: Set<UITouch>, with event: UIEvent?) {
            if case .waiting = mode { mode = .done }
            lift (touches)
        }

        // MARK: Steps
        private func startPainting () {
            timer?.invalidate ()
            guard case .waiting (let start) = mode else { return }
            mode = actions.onStrokeStart (start) ? .painting : .done
        }

        private func startMoving () {
            timer?.invalidate ()
            mode = .moving (anchor: actions.anchor (middle), zoom: actions.zoom (), spread: spread)
        }

        private func lift (_ touches: Set<UITouch>) {
            timer?.invalidate ()
            fingers.removeAll (where: touches.contains)
            switch mode {
            case .painting:
                actions.onStrokeEnd ()
                mode = .done
            case .moving where fingers.count < 2:
                actions.onCameraEnd ()
                mode = .done
            default:
                break
            }
            if fingers.isEmpty { mode = .idle }
        }

        private var middle: CGPoint {
            let points = fingers.prefix (2).map { $0.location (in: self) }
            let count = CGFloat (max (points.count, 1))
            return CGPoint (x: points.reduce (0) { $0 + $1.x } / count, y: points.reduce (0) { $0 + $1.y } / count)
        }

        /// Distance between two fingers, or 0 for one.
        private var spread: CGFloat {
            guard fingers.count >= 2 else { return 0 }
            let a = fingers[0].location (in: self), b = fingers[1].location (in: self)
            return hypot (a.x - b.x, a.y - b.y)
        }
    }
}
