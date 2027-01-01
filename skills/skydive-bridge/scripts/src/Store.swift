// Adapted from Wangnov/skydive-cli 0.3.1, skydive.swift (MIT).
// Copyright (c) 2026 Wangnov. See ../../LICENSE and NOTICE.
import AppKit
import CryptoKit
import SQLite3

let fm = FileManager.default
let storeRoot = fm.homeDirectoryForCurrentUser.appendingPathComponent(
  "Library/Application Support/com.openai.sky.dive/Tasks")

func hashText(_ s: String) -> String {
  Data(SHA256.hash(data: Data(s.utf8))).base64EncodedString()
}
func checkedFile(_ path: URL, directory: Bool = false, privateMode: Bool = false) throws -> stat {
  var info = stat()
  guard lstat(path.path, &info) == 0, info.st_uid == getuid(),
    (info.st_mode & S_IFMT) == (directory ? S_IFDIR : S_IFREG),
    !privateMode || info.st_mode & 0o077 == 0
  else { throw BridgeError.store }
  return info
}
struct Record: Codable {
  let id: Int64
  let submission_id: String
  let request: String
  let source: String
  let state: String
  let title: String?
  let reason: String?
}

// The original request and reply stay in the client. Store only correlation metadata.
struct Ticket: Codable {
  let id: String
  let profile: String
  let before: Int64
  let requestHash: String
  let tag: String
  var row: Int64?
  var submission: String?

  static func make(_ task: String, store: TaskDB) throws -> (Ticket, String) {
    let id = UUID().uuidString
    let tag = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16))
    let request = instruction(task, tag: tag)
    let ticket = Ticket(
      id: id, profile: store.profile, before: try store.highWater(),
      requestHash: hashText(request), tag: tag)
    return (ticket, request)
  }
  static func instruction(_ task: String, tag: String, language: Language = .current) -> String {
    let ok = "OK <answer> " + tag
    let no = "NO <reason> " + tag
    let suffix: String
    switch language {
    case .en:
      suffix =
        "Set only the task title to '\(ok)' on success or '\(no)' on failure. Replace the placeholder with the actual one-line answer or reason. Do not speak or type the report elsewhere."
    case .ja:
      suffix =
        "成功時は「\(ok)」、失敗時は「\(no)」の形式でタスクのタイトルだけに報告してください。山括弧の部分を実際の答えか理由の1行に置き換え、読み上げや他の場所への入力はしないでください。"
    case .zh:
      suffix = "仅在任务标题中报告，成功用“\(ok)”，失败用“\(no)”。将尖括号部分替换为一行实际答案或原因。请勿朗读或在其他地方输入报告。"
    case .ko:
      suffix =
        "성공하면 ‘\(ok)’, 실패하면 ‘\(no)’ 형식으로 작업 제목에만 보고하세요. 꺾쇠 부분을 한 줄의 실제 답이나 이유로 바꾸세요. 다른 곳에 보고 내용을 입력하거나 읽어 주지 마세요."
    case .es:
      suffix =
        "Usa solo el título de la tarea para informar. Si tienes éxito, escribe «\(ok)». Si falla, escribe «\(no)». Sustituye el marcador por la respuesta o el motivo en una línea. No leas ni escribas el informe en otro lugar."
    }
    return task + " " + suffix
  }
  func decode(_ record: Record) -> (String, String?) {
    let failed = ["failed", "cancelled", "canceled", "stopped", "error", "interrupted"]
    if failed.contains(record.state) || failed.contains(record.reason ?? "") {
      return ("failed", nil)
    }
    guard record.state == "done" else { return ("pending", nil) }
    let title = record.title ?? ""
    let end = " " + tag
    let ok = title.hasPrefix("OK ")
    guard title.utf8.count <= 65536, title.count > 3 + end.count,
      ok || title.hasPrefix("NO "), title.hasSuffix(end),
      title.rangeOfCharacter(from: .controlCharacters.union(.newlines)) == nil
    else { return ("unverified", nil) }
    let raw = String(title.dropFirst(3).dropLast(end.count))
    guard !raw.isEmpty, raw.trimmingCharacters(in: .whitespaces) == raw, !raw.contains(tag),
      !["<answer>", "<original URL>", "<reason>"].contains(raw)
    else { return ("unverified", nil) }
    return (ok ? "result" : "failed", raw)
  }
}

final class TaskDB {
  private let db: OpaquePointer
  private let file: URL
  let profile: String
  static let invalid = BridgeError.store
  static func identity(_ file: URL) throws -> String {
    let info = try checkedFile(file)
    return hashText("\(file.path)\n\(info.st_dev):\(info.st_ino)")
  }
  static func openProfiles(_ root: URL) throws -> Set<String> {
    let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.openai.sky.dive")
    guard apps.count == 1 else { throw invalid }
    let proc = Process()
    let pipe = Pipe()
    proc.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
    proc.arguments = ["-nP", "-a", "-p", String(apps[0].processIdentifier), "-Fn"]
    proc.standardOutput = pipe
    proc.standardError = FileHandle.nullDevice
    try proc.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    proc.waitUntilExit()
    guard proc.terminationStatus == 0, !apps[0].isTerminated else { throw invalid }
    let prefix = "n" + root.path + "/"
    return Set(
      String(decoding: data, as: UTF8.self).split(separator: "\n").compactMap { line in
        guard line.hasPrefix(prefix) else { return nil }
        let parts = line.dropFirst(prefix.count).split(separator: "/")
        return parts.count == 2 && parts[1] == "primary.sqlite3" ? String(parts[0]) : nil
      })
  }
  init(root: URL = storeRoot, active: (URL) throws -> Set<String> = TaskDB.openProfiles) throws {
    _ = try checkedFile(root, directory: true)
    let names = try fm.contentsOfDirectory(atPath: root.path).filter {
      $0.utf8.count == 64 && $0.allSatisfy(\.isHexDigit)
    }
    let candidates = Set(names)
    let selected = names.count > 1 ? try active(root) : candidates
    guard selected.count == 1, let name = selected.first, candidates.contains(name) else {
      throw Self.invalid
    }
    let folder = root.appendingPathComponent(name)
    _ = try checkedFile(folder, directory: true)
    for suffix in ["-wal", "-shm"] {
      _ = try checkedFile(folder.appendingPathComponent("primary.sqlite3" + suffix))
    }
    file = folder.appendingPathComponent("primary.sqlite3")
    profile = try Self.identity(file)
    var handle: OpaquePointer?
    guard sqlite3_open_v2(file.path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
      let h = handle
    else {
      sqlite3_close(handle)
      throw Self.invalid
    }
    db = h
    sqlite3_busy_timeout(h, 800)
    guard sqlite3_db_readonly(h, "main") == 1,
      sqlite3_exec(h, "PRAGMA query_only=ON; PRAGMA trusted_schema=OFF", nil, nil, nil)
        == SQLITE_OK,
      try scalar("PRAGMA user_version") == 4,
      try scalar("SELECT count(*) FROM sqlite_master WHERE name='tasks' AND type='table'") == 1,
      try scalar(
        "SELECT count(*) FROM pragma_table_info('tasks') WHERE (name='id' AND type='INTEGER' AND pk=1) OR (name='record' AND type='BLOB')"
      ) == 2
    else { throw Self.invalid }
  }
  deinit { sqlite3_close(db) }
  private func prepare(_ sql: String) throws -> OpaquePointer {
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let result = stmt
    else { throw Self.invalid }
    return result
  }
  private func scalar(_ sql: String) throws -> Int64 {
    let stmt = try prepare(sql)
    defer { sqlite3_finalize(stmt) }
    guard sqlite3_step(stmt) == SQLITE_ROW else { throw Self.invalid }
    return sqlite3_column_int64(stmt, 0)
  }
  func highWater() throws -> Int64 { try scalar("SELECT IFNULL(MAX(id),0) FROM tasks") }

  func lookup(_ ticket: Ticket) throws -> Record? {
    guard profile == ticket.profile, try Self.identity(file) == profile else {
      throw BridgeError.store
    }
    // A maintenance schema can briefly replace the task table during an active session.
    // Do not query it. Keep the reservation and let the bounded poll try again.
    let schema = try scalar("PRAGMA user_version")
    if schema == 65540 { return nil }
    guard schema == 4, try highWater() >= ticket.before
    else { throw BridgeError.store }
    let stmt = try prepare(
      """
      SELECT id, record FROM tasks
      WHERE id > ?1 AND instr(CAST(record AS TEXT), ?2) > 0
      """)
    defer { sqlite3_finalize(stmt) }
    let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    guard sqlite3_bind_int64(stmt, 1, ticket.before) == SQLITE_OK,
      sqlite3_bind_text(stmt, 2, ticket.tag, -1, transient) == SQLITE_OK
    else { throw Self.invalid }
    var matched: Record?
    while true {
      let code = sqlite3_step(stmt)
      if code == SQLITE_DONE { break }
      guard code == SQLITE_ROW, let ptr = sqlite3_column_blob(stmt, 1) else { throw Self.invalid }
      let n = Int(sqlite3_column_bytes(stmt, 1))
      guard (1...1_048_576).contains(n) else { throw Self.invalid }
      let record = try JSONDecoder().decode(Record.self, from: Data(bytes: ptr, count: n))
      if hashText(record.request) != ticket.requestHash { continue }
      guard matched == nil, record.id == sqlite3_column_int64(stmt, 0),
        record.source == "typed", !record.submission_id.isEmpty,
        ticket.row == nil || (ticket.row == record.id && ticket.submission == record.submission_id)
      else { throw BridgeError.store }
      matched = record
    }
    if ticket.row != nil && matched == nil { throw BridgeError.store }
    return matched
  }
}
