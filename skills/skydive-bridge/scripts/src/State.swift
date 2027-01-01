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

func waitForReport(_ initial: Ticket, store: TaskDB, lock: Reservation, seconds: Double = 90) throws
  -> (BridgeError, String?)
{
  var ticket = initial
  let end = ProcessInfo.processInfo.systemUptime + seconds
  repeat {
    if let record = try store.lookup(ticket) {
      if ticket.row == nil {
        ticket.row = record.id
        ticket.submission = record.submission_id
        try lock.save(ticket, new: false)
      }
      let (status, value) = ticket.decode(record)
      switch status {
      case "result":
        try lock.release(ticket.id)
        return (.reported, value)
      case "failed": return (.review, value)
      case "unverified": return (.uncertain, nil)
      default: break
      }
    }
    if seconds > 0 { usleep(400000) }
  } while ProcessInfo.processInfo.systemUptime < end
  return (.pending, nil)
}
