import StoreKit
import SwiftUI

struct PackSelectionView: View {
    @EnvironmentObject private var gameData: GameData
    @EnvironmentObject private var progress: PuzzleProgress
    @EnvironmentObject private var store: Store

    var body: some View {
        ScrollView {
            LazyVGrid (columns: [GridItem (.adaptive (minimum: 155, maximum: 260), spacing: 14)], spacing: 14) {
                ForEach (gameData.packs.filter (store.isListed)) { pack in
                    NavigationLink { LevelSelectionView (pack: pack) } label: {
                        PackCard (pack: pack, completed: progress.completedCount (in: pack),
                                  price: store.isUnlocked (pack) ? nil : store.product (for: pack)?.displayPrice)
                    }
                    .buttonStyle (.plain)
                    .accessibilityIdentifier ("pack_\(pack.id)")
                }
            }
            .padding (18)
        }
        .romanNavigation ("Collections")
        .task { await store.loadProductsPatiently () }
    }
}

// MARK: - Pack Card
struct PackCard: View {
    let pack: NonogramPack
    let completed: Int
    let price: String? // nil when the player has the pack

    private var isComplete: Bool { completed == pack.puzzles.count }
    private var sizes: String {
        let all = pack.puzzles.map (\.gridSize)
        return "\(all.min() ?? 0) to \(all.max() ?? 0) wide"
    }

    var body: some View {
        VStack (spacing: 0) {
            ZStack {
                Theme.board
                LinearGradient (colors: [pack.accentColor.opacity (0.4), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image (systemName: pack.icon)
                    .font (.system (size: 42, weight: .bold))
                    .foregroundStyle (pack.accentColor)
            }
            .frame (height: 104)
            .overlay (alignment: .topTrailing) {
                if isComplete {
                    Image (systemName: "checkmark.seal.fill")
                        .font (.title3)
                        .foregroundStyle (Theme.gold)
                        .padding (8)
                } else if let price {
                    Label (price, systemImage: "lock.fill")
                        .font (.caption.bold ())
                        .foregroundStyle (Theme.umber)
                        .padding (.horizontal, 8)
                        .padding (.vertical, 4)
                        .background (Theme.gold, in: Capsule ())
                        .padding (8)
                }
            }

            VStack (alignment: .leading, spacing: 7) {
                Text (pack.title)
                    .font (.system (.subheadline, design: .serif, weight: .bold))
                    .foregroundStyle (Theme.parchment)
                    .lineLimit (1)
                    .minimumScaleFactor (0.75)
                ProgressBar (value: Double (completed) / Double (max (pack.puzzles.count, 1)))
                HStack {
                    Text ("\(completed)/\(pack.puzzles.count)").foregroundStyle (Theme.gold)
                    Spacer ()
                    Text (sizes).foregroundStyle (Theme.parchment.opacity (0.7))
                }
                .font (.caption)
            }
            .padding (12)
        }
        .panel ()
        .clipShape (RoundedRectangle (cornerRadius: 14))
        .contentShape (Rectangle ())
        .accessibilityElement (children: .ignore)
        .accessibilityLabel ("\(pack.title), \(completed) of \(pack.puzzles.count) solved" + (price.map { ", locked, \($0)" } ?? ""))
    }
}
