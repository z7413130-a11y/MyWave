import Foundation

// Host-specific driver. All methods run on the main thread. The driver must use
// the existing signed-in account and report real native player/queue state.
// This protocol does not assume unverified private selectors or extract tokens.
protocol MyWaveNativeDriver: AnyObject {
    func perform(_ operation: String, _ arguments: [String: Any]) throws -> Any
    func queueSnapshot() throws -> MyWaveQueueSnapshot
    func enqueue(_ uris: [String]) throws
    func remove(_ entries: [MyWaveQueueEntry]) throws
}

struct MyWaveNativeError: Error {
    let message: String
}

struct MyWaveQueueEntry: Equatable {
    let uri: String
    let uid: String
    let provider: String
    var json: [String: String] { ["uri": uri, "uid": uid, "provider": provider] }
}
struct MyWaveQueueSnapshot {
    let next: [MyWaveQueueEntry]
    let previous: [MyWaveQueueEntry]
}

// Adapter preserves the Android engine's queue protocol. It does not own the
// recommendation policy or manufacture queue IDs. The host must acknowledge
// enqueue/remove and expose stable, actual entry IDs on subsequent snapshots.
final class MyWaveNativeSpotify {
    static let shared = MyWaveNativeSpotify()
    private var driver: MyWaveNativeDriver?
    var identity: String { driver == nil ? "" : sessionID }
    private var sessionID = UUID().uuidString
    func install(_ driver: MyWaveNativeDriver?) {
        self.driver = driver
        sessionID = UUID().uuidString
    }
    private func uri(_ x: Any?) throws -> String {
        guard let s = x as? String, s.range(of: "^spotify:track:[A-Za-z0-9]{22}$", options: .regularExpression) != nil else { throw MyWaveNativeError(message: "Invalid track URI") }
        return s
    }
    private func items(_ args: [String: Any]) throws -> [[String: Any]] {
        guard let items = args["items"] as? [[String: Any]], items.count <= 100 else { throw MyWaveNativeError(message: "Invalid queue items") }
        return items
    }
    func perform(_ op: String, _ args: [String: Any]) throws -> Any {
        guard let d = driver else { throw MyWaveNativeError(message: "Native Spotify driver not connected; no commands executed") }
        switch op {
        case "state":
            guard var s = try d.perform(op, args) as? [String: Any] else { throw MyWaveNativeError(message: "Invalid native player state") }
            // Fail closed on missing queue capability, rather than inventing IDs.
            if let q = try? d.queueSnapshot() {
                s["queueVisible"] = true; s["next"] = q.next.map(\.json); s["prev"] = q.previous.map(\.json)
            } else {
                s["queueVisible"] = false; s["next"] = []; s["prev"] = []
            }
            return s
        case "add":
            _ = try d.queueSnapshot()
            let uris = try items(args).map { try uri($0["uri"]) }
            if !uris.isEmpty { try d.enqueue(uris) }
            return NSNull()
        case "remove":
            let q = try d.queueSnapshot()
            var entries = [MyWaveQueueEntry]()
            for i in try items(args) {
                let u = try uri(i["uri"])
                guard let id = i["uid"] as? String, !id.isEmpty,
                      let entry = q.next.first(where: { $0.uri == u && $0.uid == id && $0.provider == "queue" }) else {
                    throw MyWaveNativeError(message: "Queue entry changed or unavailable; no removal performed")
                }
                if !entries.contains(entry) { entries.append(entry) }
            }
            if !entries.isEmpty { try d.remove(entries) }
            return NSNull()
        case "play": _ = try uri(args["uri"]); return try d.perform(op, args)
        case "profile", "seed", "get", "artwork", "library", "rootlist", "liked", "like", "pause", "resume", "next", "back":
            return try d.perform(op, args)
        default: throw MyWaveNativeError(message: "Unsupported native operation: \(op)")
        }
    }
}
