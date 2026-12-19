import AppKit
import ApplicationServices

@MainActor struct Destination {
    let app: String
    private let pid: pid_t
    private let field: AXUIElement?
    private let window: AXUIElement?

    private static func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &result) == .success else { return nil }
        return result
    }
    private static func element(_ parent: AXUIElement, _ key: String) -> AXUIElement? {
        guard let value = attribute(parent, key), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    static func capture() -> Destination? {
        guard let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != getpid(), AXIsProcessTrusted() else { return nil }
        let process = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(process, 0.1)
        let field = element(process, kAXFocusedUIElementAttribute)
        if let field {
            AXUIElementSetMessagingTimeout(field, 0.1)
            if attribute(field, kAXSubroleAttribute) as? String == kAXSecureTextFieldSubrole { return nil }
        }
        return Destination(app: app.localizedName ?? "Unknown app", pid: app.processIdentifier, field: field,
                           window: element(process, kAXFocusedWindowAttribute))
    }

    var unchanged: Bool {
        guard let now = Self.capture(), now.pid == pid, now.window == window, now.field == field else { return false }
        return true
    }

    /// Ask for only the preceding 240 UTF-16 units. Do not retain the field or window contents in history.
    var hints: [String] {
        guard let field, let raw = Self.attribute(field, kAXSelectedTextRangeAttribute),
              CFGetTypeID(raw) == AXValueGetTypeID() else { return [] }
        var cursor = CFRange()
        guard AXValueGetValue(raw as! AXValue, .cfRange, &cursor), cursor.location > 0 else { return [] }
        let size = min(cursor.location, 240)
        var range = CFRange(location: cursor.location - size, length: size)
        guard let parameter = AXValueCreate(.cfRange, &range) else { return [] }
        var value: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(field, kAXStringForRangeParameterizedAttribute as CFString,
                                                         parameter, &value) == .success, let text = value as? String else { return [] }
        return text.split { !$0.isLetter && $0 != "_" }.filter {
            (3...32).contains($0.count) && ($0.contains("_") || $0.dropFirst().contains(where: \.isUppercase))
        }.suffix(10).map(String.init)
    }

    func insertDirectly(_ text: String) -> Bool {
        guard let field, unchanged else { return false }
        var writable = DarwinBoolean(false)
        let key = kAXSelectedTextAttribute as CFString
        guard AXUIElementIsAttributeSettable(field, key, &writable) == .success, writable.boolValue else { return false }
        return AXUIElementSetAttributeValue(field, key, text as CFString) == .success
    }
}
