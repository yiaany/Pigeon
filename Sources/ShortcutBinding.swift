import AppKit

/// Physical keys keep working when the active input language changes.
struct Shortcut: Codable, Equatable {
    let code: Int64?
    // Optional for compatibility with the original single-key bindings.
    private let additionalCodes: [Int64]?
    var codes: [Int64] { code.map { [$0] + (additionalCodes ?? []) } ?? [] }
    private let bits: UInt64
    private let key: String
    var flags: CGEventFlags { CGEventFlags(rawValue: bits) }
    var modifiersOnly: Bool { key.isEmpty }

    init(code: Int64?, flags: CGEventFlags, key: String = "", additionalCodes: [Int64] = []) {
        self.additionalCodes = additionalCodes.isEmpty ? nil : additionalCodes
        self.code = code
        self.bits = flags.rawValue
        self.key = key
    }

    static let paste = Shortcut(code: 9, flags: [.maskControl, .maskAlternate], key: "V")
    var takesOverTyping: Bool {
        !modifiersOnly && flags.isEmpty && codes.count == 1 && !Self.functionKeys.contains(codes[0])
    }

    func conflicts(with other: Shortcut) -> Bool {
        if modifiersOnly && other.modifiersOnly && flags == other.flags { return code == other.code }
        if modifiersOnly { return other.flags.isSuperset(of: flags) }
        if other.modifiersOnly { return flags.isSuperset(of: other.flags) }
        return flags == other.flags && (Set(codes).isSubset(of: other.codes) || Set(other.codes).isSubset(of: codes))
    }

    static let fn = Shortcut(code: 63, flags: .maskSecondaryFn)
    static let modifier: [Int64: CGEventFlags] = [
        54: .maskCommand, 55: .maskCommand, 56: .maskShift, 60: .maskShift,
        58: .maskAlternate, 61: .maskAlternate, 59: .maskControl, 62: .maskControl, 63: .maskSecondaryFn
    ]
    private static let sides: [Int64: String] = [
        54: "Right ⌘", 55: "Left ⌘", 56: "Left ⇧", 60: "Right ⇧", 58: "Left Option",
        61: "Right Option", 59: "Left Control", 62: "Right Control", 63: "fn"
    ]
    static let functionKeys: [Int64] = [122,120,99,118,96,97,98,100,101,109,103,111,105,107,113,106,64,79,80,90]
    static let special: [Int64: String] = [
        36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 76: "⌤", 115: "↖", 116: "⇞",
        117: "⌦", 119: "↘", 121: "⇟", 123: "←", 124: "→", 125: "↓", 126: "↑"
    ]

    static func normalized(_ flags: CGEventFlags, for code: Int64) -> CGEventFlags {
        var result = flags.intersection([.maskControl, .maskAlternate, .maskShift, .maskCommand, .maskSecondaryFn])
        // macOS also sets Fn on the function and navigation keys themselves.
        if functionKeys.contains(code) || (115...126).contains(code) { result.remove(.maskSecondaryFn) }
        return result
    }

    var label: String {
        if modifiersOnly, let code, let side = Self.sides[code] { return side }
        let symbols: [(CGEventFlags, String)] = [(.maskSecondaryFn, "fn "), (.maskControl, "⌃"),
            (.maskAlternate, "⌥"), (.maskShift, "⇧"), (.maskCommand, "⌘")]
        return (symbols.filter { flags.contains($0.0) }.map(\.1).joined() + " " + key)
            .trimmingCharacters(in: .whitespaces)
    }

    func save(to defaults: UserDefaults, forKey name: String = "shortcut") {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: name) }
    }

    static func loadPaste(from defaults: UserDefaults, avoiding dictation: Shortcut) -> Shortcut? {
        if let data = defaults.data(forKey: "pasteShortcut") {
            guard let saved = try? JSONDecoder().decode(Self.self, from: data), !saved.conflicts(with: dictation) else { return nil }
            return saved
        }
        return paste.conflicts(with: dictation) ? nil : paste
    }

    static func load(from defaults: UserDefaults) -> Shortcut {
        if let data = defaults.data(forKey: "shortcut"), let saved = try? JSONDecoder().decode(Self.self, from: data) {
            return saved
        }
        switch defaults.string(forKey: "shortcut") {
        case "Right Option": return Shortcut(code: 61, flags: .maskAlternate)
        case "Right Control": return Shortcut(code: 62, flags: .maskControl)
        case "⌥ Space": return Shortcut(code: 49, flags: .maskAlternate, key: "Space")
        case "⌃ Space": return Shortcut(code: 49, flags: .maskControl, key: "Space")
        default: return .fn
        }
    }
}

struct ShortcutCapture {
    enum Result: Equatable { case waiting, cancel, save(Shortcut) }
    private var keys: [(code: Int64, name: String)] = []
    private var candidate: Shortcut?
    private(set) var prompt = "Press shortcut…"

    mutating func receive(_ type: CGEventType, code: Int64, flags: CGEventFlags, character: String = "") -> Result {
        if type == .keyDown && code == 53 { return .cancel }
        let mask = Shortcut.normalized(flags, for: code)
        if type == .keyUp {
            guard keys.contains(where: { $0.code == code }), let candidate else { return .waiting }
            return .save(candidate)
        }
        if type == .flagsChanged {
            guard let flag = Shortcut.modifier[code] else { return .waiting }
            if !mask.contains(flag) {
                if keys.isEmpty, let candidate, candidate.flags.contains(flag) { return .save(candidate) }
                return .waiting
            }
        } else if type == .keyDown {
            guard !keys.contains(where: { $0.code == code }) else { return .waiting }
            let function = Shortcut.functionKeys.firstIndex(of: code).map { "F\($0 + 1)" }
            let name = function ?? Shortcut.special[code] ?? character.uppercased()
            keys.append((code, name.isEmpty ? "Key \(code)" : name))
        } else { return .waiting }

        if let first = keys.first {
            candidate = Shortcut(code: first.code, flags: mask, key: keys.map(\.name).joined(separator: " + "),
                                 additionalCodes: keys.dropFirst().map(\.code))
        } else {
            candidate = Shortcut(code: mask.rawValue.nonzeroBitCount == 1 ? code : nil, flags: mask)
        }
        if let candidate { prompt = candidate.label }
        return .waiting
    }
}

struct ShortcutMatcher {
    enum Response: Equatable { case pass, deferKey, swallow, press, release }
    private var held = false
    private var swallowed = Set<Int64>()
    private var pending = Set<Int64>()

    var waiting: Bool { !pending.isEmpty }
    mutating func expire() { pending.removeAll() }

    mutating func receive(_ type: CGEventType, code: Int64, flags: CGEventFlags,
                          repeating: Bool, shortcut: Shortcut) -> Response {
        if type == .keyUp && swallowed.remove(code) != nil {
            guard held else { return .swallow }
            held = false
            return .release
        }
        if type == .keyDown && swallowed.contains(code) { return .swallow }
        let mask = Shortcut.normalized(flags, for: code)
        if type == .flagsChanged, let flag = Shortcut.modifier[code], shortcut.flags.contains(flag) {
            if held && !flags.contains(flag) {
                held = false
                return .release
            }
            if !held && shortcut.modifiersOnly && (shortcut.code == nil || shortcut.code == code)
                && mask == shortcut.flags {
                held = true
                return .press
            }
        }
        guard !held, swallowed.isEmpty, !shortcut.modifiersOnly else { return .pass }
        let codes = shortcut.codes
        guard type == .keyDown, !repeating, codes.contains(code), mask == shortcut.flags,
              pending.insert(code).inserted else {
            expire()
            return .pass
        }
        guard pending.count == codes.count else { return .deferKey }
        swallowed = pending
        expire()
        held = true
        return .press
    }
}
