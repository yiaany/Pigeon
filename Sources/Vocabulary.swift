import Foundation

struct Term: Codable, Identifiable, Sendable {
    var id = UUID()
    var spelling: String
    var heard: String
}

struct DictationStyle: Sendable {
    var digits = true
    var fillers = false
    var repeats = false
    var tokens: String {
        (digits ? "<digits>" : "<nodigits>") + (fillers ? "<filler>" : "<nofiller>") + (repeats ? "<verbatim>" : "<noverbatim>")
    }
}

struct Vocabulary: Sendable {
    var terms: [Term]
    var hints: [String] = []

    func prompt(_ style: DictationStyle) -> String {
        let words = (terms.prefix(40).map(\.spelling) + hints.prefix(12))
            .filter { !$0.contains("<") && !$0.contains(">") && !$0.contains("\n") }
        return style.tokens + (words.isEmpty ? "" : "\n" + words.joined(separator: ", ").prefix(640))
    }

    func apply(_ original: String) -> String {
        var substitutions: [String: String] = [:]
        for term in terms.reversed() {
            substitutions[term.spelling.lowercased()] = term.spelling
            if !term.heard.isEmpty { substitutions[term.heard.lowercased()] = term.spelling }
        }
        let keys = substitutions.keys.sorted { $0.count > $1.count }.map(NSRegularExpression.escapedPattern(for:))
        guard !keys.isEmpty, let regex = try? NSRegularExpression(
            pattern: #"(?<![\p{L}\p{M}\p{N}_])(?:"# + keys.joined(separator: "|") + #")(?![\p{L}\p{M}\p{N}_])"#,
            options: .caseInsensitive) else { return original }
        // Match once against the original: an alias must never trigger another alias.
        let text = NSMutableString(string: original)
        for match in regex.matches(in: original, range: NSRange(location: 0, length: text.length)).reversed() {
            if let value = substitutions[text.substring(with: match.range).lowercased()] {
                text.replaceCharacters(in: match.range, with: value)
            }
        }
        return text as String
    }
}
