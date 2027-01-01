import AppKit

let usage =
  "bridge status | preview < task | run [--launch] [--keep-open] < task | resume ID | finish ID --checked | release ID --reviewed | --version"
let args = Array(CommandLine.arguments.dropFirst())
var result: [String: Any] = ["submission": "none", "verified": false]
umask(0o077)

func openStore() throws -> TaskDB {
  // SQLite/WAL initialization and a maintenance migration can take a moment on launch.
  try retryRead([.store], attempts: 16) { try TaskDB() }
}

func observe(_ ticket: Ticket, store: TaskDB, lock: Reservation) throws -> BridgeError {
  let observed = try waitForReport(ticket, store: store, lock: lock)
  result["report"] = observed.text
  result["phase"] = observed.phase
  if observed.state == .reported {
    result["cleanup"] = quitAfterTask(observed.ticket, store: store)
  }
  return observed.state
}

func perform() throws -> BridgeError {
  let options = args.dropFirst()
  if args == ["preview"]
    || (args.first == "run" && Set(options).count == options.count
      && Set(options).isSubset(of: ["--launch", "--keep-open"]))
  {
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
    let desktop = try Desktop(launch: options.contains("--launch"))
    let db = try openStore()
    let (fresh, request) = try Ticket.make(task, store: db)
    var ticket = fresh
    ticket.client = desktop.instance
    ticket.keepOpen = options.contains("--keep-open")
    try desktop.submit(request) {
      guard try openStore().profile == db.profile, try db.highWater() == ticket.before
      else { throw BridgeError.store }
      try lock.save(ticket, new: true)
      result["id"] = ticket.id
      result["submission"] = "possible"
    }
    result["submission"] = "attempted"
    return try observe(ticket, store: db, lock: lock)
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
    let desktop = try Desktop(launch: false)
    result["can_show_composer"] = desktop.canShowComposer
    try desktop.inspect()
    guard result["compatible_store"] as? Bool == true else { return .store }
    return .ready
  }
  if (args.count == 2 && args[0] == "resume")
    || (args.count == 3 && args[0] == "finish" && args[2] == "--checked")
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
    let db = try openStore()
    if args[0] == "finish" {
      try finishChecked(ticket, store: db, lock: lock) {
        let desktop = try Desktop(launch: false)
        guard let owner = ticket.client, desktop.instance == owner else { throw BridgeError.review }
        try desktop.checkIdle()
      }
      result["submission"] = "none"
      result["cleanup"] = quitAfterTask(ticket, store: db)
      return .released
    }
    return try observe(ticket, store: db, lock: lock)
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
