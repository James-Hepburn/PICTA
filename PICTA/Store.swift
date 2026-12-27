import Combine
import StoreKit

/// Sells the paid level packs through the App Store. Each is bought once and kept for good.
final class Store: ObservableObject {
    static let shared = Store (productIDs: GameData.shared.packs.compactMap (\.productID))

    @Published private(set) var owned: Set<String>
    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var isBusy = false
    /// Something to tell the player, such as a payment that didn't go through.
    @Published var message: String?

    private let productIDs: [String]
    private let defaults: UserDefaults
    private let ownedKey = "ownedPacks"
    private var updates: Task<Void, Never>?

    init (productIDs: [String], defaults: UserDefaults = .standard) {
        self.productIDs = productIDs
        self.defaults = defaults
        owned = Set (defaults.stringArray (forKey: ownedKey) ?? []) // so owned packs open at once, even offline
    }

    /// Cleaning up on the main actor, the compiler's default here, crashed in tests on iOS 26.3.
    nonisolated deinit { updates?.cancel () }

    // MARK: What the player can see and play
    func isUnlocked (_ pack: NonogramPack) -> Bool { pack.productID.map (owned.contains) ?? true }

    /// A paid pack stays hidden until the App Store can sell it, so nobody meets a shop that doesn't work.
    func isListed (_ pack: NonogramPack) -> Bool { isUnlocked (pack) || product (for: pack) != nil }

    func product (for pack: NonogramPack) -> Product? { pack.productID.flatMap { products[$0] } }

    /// All levels of an unlocked pack, or the free first level of a locked one.
    func playable (_ pack: NonogramPack) -> [NonogramPuzzle] {
        isUnlocked (pack) ? pack.puzzles : Array (pack.puzzles.prefix (1))
    }

    // MARK: App Store
    func start () {
        guard updates == nil else { return }
        // Purchases approved later, made on another device, or refunded.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified (let transaction) = result { await transaction.finish () }
                await self?.refreshOwned ()
            }
        }
        Task { await refreshOwned () }
    }

    /// Cheap to repeat: it asks only while something is missing, for example after a launch without a connection.
    func loadProducts () async {
        guard products.count < productIDs.count, let found = try? await Product.products (for: productIDs) else { return }
        products = Dictionary (found.map { ($0.id, $0) }) { first, _ in first }
    }

    /// Keeps asking for a while, because the first answer can come back empty. Stops when the screen closes.
    func loadProductsPatiently () async {
        for delay in [0, 1, 2, 4, 8, 15] {
            try? await Task.sleep (for: .seconds (delay))
            guard !Task.isCancelled, products.count < productIDs.count else { return }
            await loadProducts ()
        }
    }

    func refreshOwned () async {
        var current: Set<String> = []
        for await result in Transaction.currentEntitlements {
            if case .verified (let transaction) = result, transaction.revocationDate == nil { current.insert (transaction.productID) }
        }
        setOwned (current)
    }

    func buy (_ product: Product) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await product.purchase () {
            case .success (.verified (let transaction)):
                setOwned (owned.union ([transaction.productID]))
                await transaction.finish ()
            case .success (.unverified):
                message = "The App Store could not confirm this purchase."
            case .pending:
                message = "Your purchase needs approval. The levels unlock as soon as it is approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "The purchase didn't go through. Please try again."
        }
    }

    func restore () async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync ()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            message = "The App Store can't be reached. Please try again later."
            return
        }
        await refreshOwned ()
        message = owned.isEmpty ? "There are no purchases to restore on this Apple Account." : "Your purchases are restored."
    }

    private func setOwned (_ ids: Set<String>) {
        guard ids != owned else { return }
        owned = ids
        defaults.set (Array (ids), forKey: ownedKey)
    }
}
