import AppKit

func value<T>(_ node: AXUIElement, _ key: String) -> T? {
    var raw: CFTypeRef?
    guard AXUIElementCopyAttributeValue(node, key as CFString, &raw) == .success else { return nil }
    return raw as? T
}

func totals(_ node: AXUIElement, depth: Int = 0) -> [String] {
    guard depth < 20 else { return [] }
    if (value(node, "AXIdentifier") as String?) == "displayedTotal",
       let amount: String = value(node, "AXValue") { return [amount] }
    return (value(node, "AXChildren") as [AXUIElement]? ?? []).flatMap { totals($0, depth: depth + 1) }
}

let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "dev.skydivebridge.quotelab")
guard apps.count == 1, let app = apps.first, AXIsProcessTrusted() else {
    print("Open QuoteLab and check host Accessibility permission.")
    exit(1)
}
let root = AXUIElementCreateApplication(app.processIdentifier)
let windows: [AXUIElement] = value(root, "AXWindows") ?? []
let displayed = windows.flatMap { totals($0) }
guard displayed.count == 1 else {
    print("Could not identify one displayed total.")
    exit(1)
}
print("QuoteLab UI  " + displayed[0])
let reply = try JSONSerialization.jsonObject(with: FileHandle.standardInput.readDataToEndOfFile()) as? [String: Any]
guard reply?["state"] as? String == "reported", let report = reply?["report"] as? String else {
    print("Missing Skydive report.")
    exit(1)
}
let expected = 3 * 120 * 80 / 100
print("Expected     $\(expected)")
guard displayed[0] == "$\(expected)", ["\(expected)", "$\(expected)"].contains(report) else {
    print("FAIL  Check displayed and reported totals.")
    exit(1)
}
print("PASS  UI, report and expected total match")
