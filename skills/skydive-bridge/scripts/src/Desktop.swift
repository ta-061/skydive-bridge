import AppKit
import Security

private typealias Element = AXUIElement
private func attribute<T>(_ element: Element, _ name: String) -> T? {
  var value: CFTypeRef?
  guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else {
    return nil
  }
  return value as? T
}
private func children(_ element: Element) -> [Element] { attribute(element, "AXChildren") ?? [] }
private func title(_ element: Element) -> String? { attribute(element, "AXTitle") }

func checkEditor(_ value: String?, expected: String, focused: Bool) throws {
  guard focused, let value, value.utf8.elementsEqual(expected.utf8) else { throw BridgeError.draft }
}

final class Desktop {
  static let locations = [
    FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      ".codex/skydive/Skydive.app"),
    URL(fileURLWithPath: "/Applications/ChatGPT.app/Contents/Resources/Skydive.app"),
  ]
  static let identifier = "com.openai.sky.dive"
  static var instances: [NSRunningApplication] {
    NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
  }
  static var trustedInstall: Bool { locations.contains(where: authentic) }

  private static func authentic(_ path: URL) -> Bool {
    var code: SecStaticCode?
    var requirement: SecRequirement?
    let rule =
      "anchor apple generic and identifier \"com.openai.sky.dive\" and certificate leaf[subject.OU] = \"2DC432GLL2\""
    let flags = SecCSFlags(rawValue: 0)
    guard SecStaticCodeCreateWithPath(path as CFURL, flags, &code) == errSecSuccess, let code,
      SecRequirementCreateWithString(rule as CFString, flags, &requirement) == errSecSuccess,
      let requirement
    else { return false }
    return SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess
  }

  private let app: NSRunningApplication
  private let root: Element

  init(launch: Bool) throws {
    guard let installed = Self.locations.first(where: Self.authentic) else { throw BridgeError.app }
    guard AXIsProcessTrusted() else { throw BridgeError.access }
    if Self.instances.isEmpty && launch {
      var finished = false
      NSWorkspace.shared.openApplication(at: installed, configuration: .init()) { _, _ in
        finished = true
      }
      let start = ProcessInfo.processInfo.systemUptime
      while !finished && ProcessInfo.processInfo.systemUptime - start < 12 {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
      }
    }
    let running = Self.instances
    guard running.count == 1, let app = running.first, let path = app.bundleURL,
      Self.locations.contains(where: { $0.path == path.path }), Self.authentic(path)
    else {
      throw BridgeError.app
    }
    self.app = app
    root = AXUIElementCreateApplication(app.processIdentifier)
    AXUIElementSetMessagingTimeout(root, 1)
  }

  private func idleMenu() throws -> [Element] {
    guard !app.isTerminated,
      Self.instances.map({ $0.processIdentifier }) == [app.processIdentifier],
      let bar: Element = attribute(root, "AXMenuBar")
    else { throw BridgeError.controls }
    let session = children(bar).filter { Control.session.matches(title($0)) }
    let items = session.flatMap(children).flatMap(children)
    let stop = items.filter { Control.stop.matches(title($0)) }
    guard session.count == 1, stop.count == 1, let enabled: Bool = attribute(stop[0], "AXEnabled")
    else {
      throw BridgeError.controls
    }
    guard !enabled else { throw BridgeError.busy }
    return items
  }

  private func editor() throws -> Element? {
    var queue: [Element] = attribute(root, "AXWindows") ?? []
    var found: Element?
    var index = 0
    while index < queue.count {
      guard queue.count <= 600 else { throw BridgeError.controls }
      let item = queue[index]
      index += 1
      if (attribute(item, "AXRole") as String?) == "AXTextArea",
        Control.field.matches(attribute(item, "AXDescription"))
      {
        var pid: pid_t = 0
        guard found == nil, AXUIElementGetPid(item, &pid) == .success,
          pid == app.processIdentifier
        else { throw BridgeError.controls }
        found = item
      }
      queue += children(item)
    }
    return found
  }

  private func emptyEditor(open: Bool) throws -> Element {
    var shown = false
    for _ in 0..<(open ? 40 : 1) {
      do {
        let menu = try idleMenu()
        if let field = try editor() {
          try checkEditor(attribute(field, "AXValue"), expected: "", focused: true)
          return field
        }
        let show = menu.filter { Control.show.matches(title($0)) }
        if open && !shown && show.count == 1 && (attribute(show[0], "AXEnabled") as Bool?) == true {
          shown = true
          AXUIElementPerformAction(show[0], "AXPress" as CFString)
        }
      } catch BridgeError.controls where open {}
      if open { usleep(150000) }
    }
    throw BridgeError.controls
  }

  func inspect() throws { _ = try emptyEditor(open: false) }

  // Only Return is synthesized. Verify the target and exact UTF-8 draft first.
  func submit(_ request: String, beforeReturn: () throws -> Void) throws {
    let field = try emptyEditor(open: true)
    _ = app.activate(options: [])
    usleep(250000)
    if (attribute(field, "AXFocused") as Bool?) != true {
      AXUIElementPerformAction(field, "AXPress" as CFString)
      usleep(350000)
    }
    AXUIElementSetAttributeValue(field, "AXFocused" as CFString, kCFBooleanTrue)
    usleep(180000)
    func verify(_ expected: String) throws {
      _ = try idleMenu()
      guard let current = try editor(), CFEqual(current, field),
        let focus: Element = attribute(root, "AXFocusedUIElement"), CFEqual(focus, field)
      else { throw BridgeError.draft }
      try checkEditor(
        attribute(field, "AXValue"), expected: expected,
        focused: attribute(field, "AXFocused") == true)
    }
    try verify("")
    guard
      AXUIElementSetAttributeValue(field, "AXValue" as CFString, request as CFString) == .success,
      let down = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: true),
      let up = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: false)
    else { throw BridgeError.draft }
    usleep(400000)
    try verify(request)
    try beforeReturn()
    try verify(request)
    down.flags = []
    up.flags = []
    down.postToPid(app.processIdentifier)
    up.postToPid(app.processIdentifier)
  }
}
