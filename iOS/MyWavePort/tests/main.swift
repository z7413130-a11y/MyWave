import Foundation

func check(_ value: Bool, _ message: String) { if !value { fatalError(message) } }
let a = "spotify:track:AAAAAAAAAAAAAAAAAAAAAA"
let b = "spotify:track:BBBBBBBBBBBBBBBBBBBBBB"
let c = "spotify:track:CCCCCCCCCCCCCCCCCCCCCC"
final class FakeDriver: MyWaveNativeDriver {
    var queue = [MyWaveQueueEntry(uri:a,uid:"user-1",provider:"queue"), MyWaveQueueEntry(uri:b,uid:"context-1",provider:"context")]
    var available = true
    var commands = [String]()
    func perform(_ operation: String, _ arguments: [String : Any]) throws -> Any { commands.append(operation); return operation == "profile" ? ["id":"test-account"] : ["playing":true] }
    func queueSnapshot() throws -> MyWaveQueueSnapshot { if !available { throw MyWaveNativeError(message:"unavailable") }; return MyWaveQueueSnapshot(next:queue,previous:[]) }
    func enqueue(_ uris: [String]) throws { for u in uris { queue.append(MyWaveQueueEntry(uri:u,uid:"native-\(queue.count)",provider:"queue")) } }
    func remove(_ entries: [MyWaveQueueEntry]) throws { queue.removeAll { entries.contains($0) } }
}
func rejected(_ f: () throws -> Any) -> Bool { do { _ = try f(); return false } catch { return true } }
let bridge = MyWaveNativeSpotify.shared
check(bridge.identity.isEmpty,"disconnected identity")
check(rejected { try bridge.perform("add",["items":[["uri":c]]]) },"must fail without driver")
let d = FakeDriver(); bridge.install(d)
let session = bridge.identity; check(!session.isEmpty,"connected identity")
let profile = try bridge.perform("profile",[:]) as! [String:String]; check(profile["id"] == "test-account","native profile")
_ = try bridge.perform("add",["items":[["uri":c]]])
let state = try bridge.perform("state",[:]) as! [String:Any]
check(state["queueVisible"] as? Bool == true,"queue visible")
let next = state["next"] as! [[String:String]]
check(next.count == 3 && next.last?["uid"] == "native-2","actual IDs forwarded")
check(rejected { try bridge.perform("remove",["items":[["uri":b,"uid":"context-1"]]]) },"context must not be deleted")
check(rejected { try bridge.perform("remove",["items":[["uri":c,"uid":"native-2"],["uri":a,"uid":"wrong"]]]) },"no partial removal on validation failure")
check(d.queue.count == 3,"queue unchanged")
_ = try bridge.perform("remove",["items":[["uri":c,"uid":"native-2"]]])
check(d.queue.count == 2 && d.queue.first?.uid == "user-1","exact entry removal")
check(rejected { try bridge.perform("add",["items":[["uri":"bad"]]]) },"invalid uri rejected")
_ = try bridge.perform("play",["uri":a]); _ = try bridge.perform("pause",[:]); _ = try bridge.perform("next",[:]); check(d.commands.suffix(3) == ["play","pause","next"],"forwarded playback")
d.available = false
let unavailable = try bridge.perform("state",[:]) as! [String:Any]; check(unavailable["queueVisible"] as? Bool == false,"no fake queue")
check(rejected { try bridge.perform("add",["items":[["uri":c]]]) },"no enqueue without visible queue")
bridge.install(d); check(bridge.identity != session,"new session")
bridge.install(nil); check(bridge.identity.isEmpty,"disconnect")
print("PASS: native driver contract, stable IDs, queue validation, playback forwarding, disconnect (mock host only)")
