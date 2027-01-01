import Foundation
import SQLite3

var checks = 0
func check(_ ok: @autoclosure () throws -> Bool, line: Int = #line) throws {
  guard try ok() else { fatalError("Failed at line \(line)") }
  checks += 1
}
func rejects(_ error: BridgeError, line: Int = #line, _ f: () throws -> Void) {
  do {
    try f()
    fatalError("Expected \(error) at \(line)")
  } catch let actual as BridgeError where actual == error { checks += 1 } catch {
    fatalError("Unexpected error at \(line): \(error)")
  }
}

umask(0o077)
let tmp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try fm.createDirectory(at: tmp, withIntermediateDirectories: false)
defer { try? fm.removeItem(at: tmp) }

for code in BridgeError.allCases {
  try check(Set(Language.allCases.map { code.message($0) }).count == 5)
}
for c in Control.allCases {
  try check(c.names.count == 5 && c.names.allSatisfy { c.matches($0) })
  try check(!c.matches(nil) && !c.matches("Other") && !c.matches(c.names[0] + " 2"))
}
for (l, expected) in [
  ("ja_JP", Language.ja), ("zh-Hans", .zh), ("es-MX", .es), ("KO", .ko), ("pt", .en),
] {
  try check(Language.resolve(l) == expected)
}
let task = "電卓で計算 🔢 中文 한국어 español — 2+2"
for language in Language.allCases {
  let wire = Ticket.instruction(task, tag: "TEST", language: language)
  try check(
    wire.hasPrefix(task + " ") && wire.contains("OK <answer> TEST")
      && wire.contains("NO <reason> TEST"))
}
try check(readTask(Data((task + "\n").utf8)) == task)
try check(readTask(Data(String(repeating: "🔢", count: 400).utf8)).utf16.count == 800)
for text in ["", "  a", "a\nb", "a\u{2028}b", "a\u{0}", String(repeating: "🔢", count: 401)] {
  rejects(.input) { _ = try readTask(Data(text.utf8)) }
}
rejects(.input) { _ = try readTask(Data([255])) }
try checkEditor(task, expected: task, focused: true)
rejects(.draft) { try checkEditor("existing", expected: "", focused: true) }
rejects(.draft) { try checkEditor(nil, expected: "", focused: true) }
rejects(.draft) { try checkEditor(task, expected: task, focused: false) }

let profile = tmp.appendingPathComponent(String(repeating: "a", count: 64))
try fm.createDirectory(at: profile, withIntermediateDirectories: false)
var handle: OpaquePointer?
try check(
  sqlite3_open(profile.appendingPathComponent("primary.sqlite3").path, &handle) == SQLITE_OK)
defer { sqlite3_close(handle) }
func execute(_ sql: String) throws {
  try check(sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK)
}
try execute("PRAGMA journal_mode=WAL; CREATE TABLE tasks(id INTEGER PRIMARY KEY, record BLOB);")
rejects(.store) { _ = try TaskDB(root: tmp) }
try execute("PRAGMA user_version=4")
let db = try TaskDB(root: tmp)
let (ticket, request) = try Ticket.make(task, store: db)
let folder = tmp.appendingPathComponent("state")
do {
  let lock = try Reservation(folder: folder)
  try lock.save(ticket, new: true)
  rejects(.busy) { _ = try Reservation(folder: folder) }
  rejects(.pending) { try lock.save(ticket, new: true) }
  rejects(.review) { try lock.release("wrong") }
  try check(waitForReport(ticket, store: db, lock: lock, seconds: 0).state == .pending)
  let data = try Data(contentsOf: folder.appendingPathComponent("pending.json"))
  try check(!String(decoding: data, as: UTF8.self).contains("電卓"))
}
let lock = try Reservation(folder: folder)
try check(lock.load()?.id == ticket.id)
func record(
  _ id: Int, _ state: String, _ title: String, submission: String = "test", body: String = request,
  reason: String? = nil
) throws {
  let data = try JSONSerialization.data(withJSONObject: [
    "request": body, "id": id, "submission_id": submission,
    "state": state, "title": title, "source": "typed", "reason": reason ?? "",
  ])
  let hex = data.map { String(format: "%02x", $0) }.joined()
  try execute("INSERT OR REPLACE INTO tasks VALUES (\(id), X'\(hex)')")
}
try record(1, "done", "OK fake \(ticket.tag)", body: "unrelated \(ticket.tag)")
try check(db.lookup(ticket) == nil)
try record(2, "running", "")
try check(waitForReport(ticket, store: db, lock: lock, seconds: 0).state == .pending)
let bound = try lock.load()!
try check(bound.row == 2)
try record(2, "done", "OK 4 incorrect")
try check(waitForReport(bound, store: db, lock: lock, seconds: 0).state == .uncertain)
try record(2, "done", "NO 失敗 \(ticket.tag)")
try check(waitForReport(bound, store: db, lock: lock, seconds: 0).state == .review)
try record(2, "done", "OK 4 \(ticket.tag)", submission: "different")
rejects(.store) { _ = try db.lookup(bound) }
try record(2, "done", "OK 4 \(ticket.tag)")
try record(3, "done", "OK 4 \(ticket.tag)")
rejects(.store) { _ = try db.lookup(bound) }
try execute("DELETE FROM tasks WHERE id=3")
let result = try waitForReport(bound, store: db, lock: lock, seconds: 0)
try check(result.state == .reported && result.text == "4")
try check(lock.load() == nil)

// No UI, microphone or real task DB in these tests.
final class TestApp: SessionApp {
  var instance: ClientInstance?
  var denied: BridgeError?
  var checks = 0
  var quits = 0
  var duringCheck: (() throws -> Void)?
  func checkIdle() throws {
    checks += 1
    if let denied { throw denied }
    try duringCheck?()
  }
  func quit() throws -> String {
    quits += 1
    return "quit"
  }
}
let fake = TestApp()
let client = ClientInstance(pid: 1234, started: 12345.125)
fake.instance = client
let (next, wire) = try Ticket.make(task, store: db)
var live = next
live.client = client
try lock.save(live, new: true)
try check(lock.load()?.client == client)
try record(3, "paused", "", body: wire, reason: "interrupted")
let paused = try waitForReport(live, store: db, lock: lock, seconds: 0)
try check(paused.state == .pending && paused.phase == "paused")
try check(lock.load()?.id == live.id)
try check(quitAfterTask(paused.ticket, store: db) { fake } == "other_activity")
rejects(.review) { try finishChecked(paused.ticket, store: db, lock: lock) {} }
try check(fake.quits == 0)
var ticks = 0
let resumed = try waitForReport(paused.ticket, store: db, lock: lock, seconds: 10) {
  ticks += 1
  switch ticks {
  case 1: try record(3, "interrupted", "", body: wire)
  case 2: try record(3, "running", "", body: wire)
  case 3: try record(3, "done", "", body: wire)
  case 4: try record(3, "done", "OK 4 \(live.tag)", body: wire)
  default: fatalError("Did not recover the original task")
  }
}
try check(ticks == 4 && resumed.state == .reported && resumed.text == "4")
try check(resumed.ticket.id == live.id && db.highWater() == 3 && lock.load() == nil)
func cleanup(_ ticket: Ticket) -> String { quitAfterTask(ticket, store: db) { fake } }
var manual = resumed.ticket
manual.keepOpen = true
try check(cleanup(manual) == "kept_open")
manual.keepOpen = nil
manual.client = nil
try check(cleanup(manual) == "unknown_instance")
fake.instance = ClientInstance(pid: client.pid, started: client.started + 1)
try check(cleanup(resumed.ticket) == "different_instance")
try check(fake.checks == 0)
fake.instance = client
for err in [BridgeError.busy, .draft, .controls] {
  fake.denied = err
  try check(cleanup(resumed.ticket) == "skipped_" + err.rawValue)
}
fake.denied = nil
fake.duringCheck = { try record(4, "running", "", body: "other session") }
try check(cleanup(resumed.ticket) == "other_activity")
try check(fake.quits == 0)
fake.duringCheck = nil
try execute("DELETE FROM tasks WHERE id=4")
try check(cleanup(resumed.ticket) == "quit" && fake.quits == 1)

let (last, finalWire) = try Ticket.make(task, store: db)
var finalTicket = last
finalTicket.client = client
try lock.save(finalTicket, new: true)
try record(4, "stopped", "", body: finalWire)
let stopped = try waitForReport(finalTicket, store: db, lock: lock, seconds: 10) {
  fatalError("Stop must be honored immediately")
}
try check(stopped.phase == "stopped" && stopped.state == .review)
rejects(.review) { try finishChecked(stopped.ticket, store: db, lock: lock) {} }
try check(cleanup(stopped.ticket) == "other_activity" && fake.quits == 1)
try record(4, "done", "", body: finalWire, reason: "cancelled")
rejects(.review) { try finishChecked(stopped.ticket, store: db, lock: lock) {} }
try record(4, "done", "NO partial \(last.tag)", body: finalWire)
let partial = try waitForReport(stopped.ticket, store: db, lock: lock, seconds: 0)
try check(partial.state == .review && partial.text == "partial")
rejects(.busy) {
  try finishChecked(partial.ticket, store: db, lock: lock) { throw BridgeError.busy }
}
try check(lock.load()?.id == last.id)
rejects(.review) {
  try finishChecked(partial.ticket, store: db, lock: lock) {
    try record(5, "running", "", body: "unrelated")
  }
}
try check(lock.load()?.id == last.id)
try execute("DELETE FROM tasks WHERE id=5")
try finishChecked(partial.ticket, store: db, lock: lock) { try fake.checkIdle() }
try check(lock.load() == nil)
try check(cleanup(partial.ticket) == "quit" && fake.quits == 2)

var probes = 0
try retryRead([.controls], attempts: 3, interval: 0) {
  probes += 1
  if probes < 3 { throw BridgeError.controls }
}
try check(probes == 3)
probes = 0
rejects(.draft) {
  try retryRead([.controls], attempts: 3, interval: 0) {
    probes += 1
    throw BridgeError.draft
  }
}
try check(probes == 1)
probes = 0
rejects(.store) {
  try retryRead([.store], attempts: 2, interval: 0) {
    probes += 1
    throw BridgeError.store
  }
}
try check(probes == 2)

try execute("PRAGMA user_version=65540")
try check(db.lookup(bound) == nil)
try execute("PRAGMA user_version=5")
rejects(.store) { _ = try db.lookup(bound) }
print("\(checks) offline checks passed")
