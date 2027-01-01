import AppKit

let usage =
  "bridge status | preview < task | run [--launch] < task | resume ID | release ID --reviewed | --version"
let args = Array(CommandLine.arguments.dropFirst())
var result: [String: Any] = ["submission": "none", "verified": false]
umask(0o077)

func perform() throws -> BridgeError {
  if args == ["preview"] || args == ["run"] || args == ["run", "--launch"] {
    let task = try readTask(FileHandle.standardInput.readData(ofLength: 4097))
    if args[0] == "preview" {
      result["request"] = Ticket.instruction(task, tag: "PREVIEW")
      return .preview
    }
    let lock = try Reservation()
    defer { withExtendedLifetime(lock) {} }
    if let old = try lock.load() {
      result["id"] = old.id
      result["submission"] = "outstanding"
      return .pending
    }
    let desktop = try Desktop(launch: args.count == 2)
    let db = try TaskDB()
    let (ticket, request) = try Ticket.make(task, store: db)
    try desktop.submit(request) {
      guard try TaskDB().profile == db.profile else { throw BridgeError.store }
      try lock.save(ticket, new: true)
      result["id"] = ticket.id
      result["submission"] = "possible"
    }
    result["submission"] = "attempted"
    let (state, text) = try waitForReport(ticket, store: db, lock: lock)
    result["report"] = text
    return state
  }
  if args == ["status"] {
    result["installed"] = Desktop.trustedInstall
    result["running"] = Desktop.instances.count == 1
    result["accessibility"] = AXIsProcessTrusted()
    result["compatible_store"] = (try? TaskDB()) != nil
    let lock = try Reservation()
    if let old = try lock.load() {
      result["submission"] = "outstanding"
      result["id"] = old.id
      return .pending
    }
    try Desktop(launch: false).inspect()
    guard result["compatible_store"] as? Bool == true else { return .store }
    return .ready
  }
  if (args.count == 2 && args[0] == "resume")
    || (args.count == 3 && args[0] == "release" && args[2] == "--reviewed")
  {
    result["submission"] = "outstanding"
    let lock = try Reservation()
    guard let ticket = try lock.load(), ticket.id == args[1] else { return .review }
    result["id"] = ticket.id
    if args[0] == "release" {
      try lock.release(ticket.id)
      result["submission"] = "none"
      return .released
    }
    let (state, text) = try waitForReport(ticket, store: TaskDB(), lock: lock)
    result["report"] = text
    return state
  }
  return .usage
}

if args == ["--version"] {
  print("skydive-bridge 0.2.0")
  exit(0)
}
if args == ["--help"] {
  print(usage)
  exit(0)
}
let state: BridgeError
do { state = try perform() } catch let error as BridgeError { state = error } catch {
  state = result["id"] == nil ? .storage : .uncertain
}
if state == .usage { result["usage"] = usage }
result["state"] = state.rawValue
result["message"] = state.message(.current)
result["language"] = String(describing: Language.current)
print(
  String(
    decoding: try JSONSerialization.data(withJSONObject: result, options: .sortedKeys),
    as: UTF8.self))
exit([.reported, .ready, .preview, .released].contains(state) ? 0 : 2)
