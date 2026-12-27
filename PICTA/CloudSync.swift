import Foundation

protocol CloudStore: AnyObject {
    func data (forKey key: String) -> Data?
    func set (_ value: Any?, forKey key: String)
    @discardableResult func synchronize () -> Bool
}

extension NSUbiquitousKeyValueStore: CloudStore {}

/// Shares solved levels, stars and daily mosaics between the player's devices through their own iCloud account.
/// Levels in progress stay on the device they were started on.
final class CloudSync {
    static let shared = CloudSync (cloud: NSUbiquitousKeyValueStore.default, progress: .shared)

    static let key = "progress"
    private let cloud: CloudStore
    private let progress: PuzzleProgress
    private var observer: NSObjectProtocol?
    /// Called when another device's progress has arrived.
    var onMerge: (() -> Void)?

    init (cloud: CloudStore, progress: PuzzleProgress) {
        self.cloud = cloud
        self.progress = progress
    }

    /// Cleaning up on the main actor, the compiler's default here, crashed in tests on iOS 26.3.
    nonisolated deinit {}

    func start () {
        observer = NotificationCenter.default.addObserver (
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: cloud, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.sync () }
            }
        cloud.synchronize ()
        sync ()
    }

    /// Takes in what the cloud has, then sends back anything it is missing.
    func sync () {
        var remote = ProgressSnapshot ()
        if let data = cloud.data (forKey: Self.key) {
            // Unreadable data may come from a newer version of the app. Leave it alone.
            guard let saved = try? JSONDecoder ().decode (ProgressSnapshot.self, from: data) else { return }
            remote = saved
        }
        let before = progress.snapshot
        progress.merge (remote)
        if progress.snapshot != before { onMerge? () }

        // The cloud keeps its own "last", or two devices would keep overwriting each other's.
        let updated = remote.merged (with: progress.snapshot)
        if updated != remote, let data = try? JSONEncoder ().encode (updated) {
            cloud.set (data, forKey: Self.key)
        }
    }
}
