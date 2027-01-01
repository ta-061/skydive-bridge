import Foundation

// One advisory lock per Mac user, plus a durable reservation before Return.
// The reservation survives a killed CLI, a timeout or an ambiguous response.
final class Reservation {
  private let fd: Int32
  private let path: URL
  static let folder = fm.homeDirectoryForCurrentUser.appendingPathComponent(
    "Library/Application Support/SkydiveBridge")

  init(folder: URL = Reservation.folder) throws {
    try fm.createDirectory(
      at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    guard (try? checkedFile(folder, directory: true, privateMode: true)) != nil else {
      throw BridgeError.storage
    }
    path = folder.appendingPathComponent("pending.json")
    let lock = folder.appendingPathComponent("session.lock")
    let handle = open(lock.path, O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
    guard handle >= 0 else { throw BridgeError.storage }
    guard flock(handle, LOCK_EX | LOCK_NB) == 0 else {
      close(handle)
      throw BridgeError.busy
    }
    fd = handle
  }
  deinit { close(fd) }

  func load() throws -> Ticket? {
    var info = stat()
    if lstat(path.path, &info) != 0 {
      if errno == ENOENT { return nil }
      throw BridgeError.storage
    }
    guard (try? checkedFile(path, privateMode: true)) != nil, info.st_size <= 16384,
      let ticket = try? JSONDecoder().decode(Ticket.self, from: Data(contentsOf: path)),
      UUID(uuidString: ticket.id) != nil, ticket.before >= 0,
      ticket.tag.utf8.count == 16, ticket.tag.allSatisfy(\.isHexDigit),
      (ticket.row == nil) == (ticket.submission == nil)
    else { throw BridgeError.storage }
    return ticket
  }
  func save(_ ticket: Ticket, new: Bool) throws {
    let existing = try load()
    guard new ? existing == nil : existing?.id == ticket.id else { throw BridgeError.pending }
    try JSONEncoder().encode(ticket).write(to: path, options: .atomic)
  }
  func release(_ id: String) throws {
    guard try load()?.id == id else { throw BridgeError.review }
    try fm.removeItem(at: path)
  }
}

func readTask(_ data: Data) throws -> String {
  guard data.count <= 4096, var text = String(data: data, encoding: .utf8) else {
    throw BridgeError.input
  }
  if text.last == "\n" || text.last == "\r\n" { text.removeLast() }
  guard (1...800).contains(text.utf16.count),
    text == text.trimmingCharacters(in: .whitespacesAndNewlines),
    text.rangeOfCharacter(from: .controlCharacters.union(.newlines)) == nil
  else { throw BridgeError.input }
  return text
}

// Restricted to reads or a pre-submit focus check. Never wrap a write, Return or launch.
func retryRead<T>(
  _ retryable: [BridgeError], attempts: Int = 12, interval: useconds_t = 250_000,
  _ body: () throws -> T
) throws -> T {
  var remaining = attempts
  while true {
    do { return try body() } catch let error as BridgeError
      where retryable.contains(error) && remaining > 1
    {
      remaining -= 1
      if interval > 0 { usleep(interval) }
    }
  }
}

struct Observation {
  let state: BridgeError
  let text: String?
  let ticket: Ticket
  let phase: String
}

func waitForReport(
  _ initial: Ticket, store: TaskDB, lock: Reservation, seconds: Double = 180,
  settle: Double = 4, waitTick: () throws -> Void = { usleep(400_000) }
) throws -> Observation {
  var ticket = initial
  var phase = "waiting"
  var settlingSince: Double?
  let end = ProcessInfo.processInfo.systemUptime + seconds
  func observation(_ state: BridgeError, _ text: String? = nil) -> Observation {
    Observation(state: state, text: text, ticket: ticket, phase: phase)
  }
  repeat {
    // Keep polling the same receipt through incidental mouse pauses and short DB locks.
    let record = try retryRead([.store], attempts: seconds > 0 ? 6 : 1) {
      try store.lookup(ticket)
    }
    if let record {
      if ticket.row == nil {
        ticket.row = record.id
        ticket.submission = record.submission_id
        try lock.save(ticket, new: false)
      }
      phase = record.phase
      let (status, value) = ticket.decode(record)
      switch status {
      case "result":
        try lock.release(ticket.id)
        return observation(.reported, value)
      case "failed", "unverified":
        if status == "failed" && phase != "interrupted" { return observation(.review, value) }
        // A transient interruption may clear. A title may also arrive after "done".
        let now = ProcessInfo.processInfo.systemUptime
        if settlingSince == nil { settlingSince = now }
        if now >= end || now - (settlingSince ?? now) >= settle {
          return observation(status == "failed" ? .review : .uncertain, value)
        }
      default: settlingSince = nil
      }
    }
    if seconds > 0 { try waitTick() }
  } while ProcessInfo.processInfo.systemUptime < end
  if settlingSince != nil { return observation(phase == "interrupted" ? .review : .uncertain) }
  return observation(.pending)
}

// The caller must already have inspected the destination. This command never submits.
// Unknown, active, stale, replaced and explicitly stopped requests keep the original hold.
func finishChecked(
  _ ticket: Ticket, store: TaskDB, lock: Reservation, inspectIdle: () throws -> Void
) throws {
  guard ticket.client != nil, try lock.load()?.id == ticket.id, try store.finishedAlone(ticket)
  else { throw BridgeError.review }
  try inspectIdle()
  guard try store.finishedAlone(ticket) else { throw BridgeError.review }
  try lock.release(ticket.id)
}
