import Testing
@testable import Pigeon

@Test func mixedScriptCorrectionsAreLiteral() {
    let words = Vocabulary(terms: [.init(spelling: "SwiftUI", heard: "свифт юай"), .init(spelling: "C++", heard: "си плюс плюс"), .init(spelling: "Lang", heard: "SwiftUI")])
    #expect(words.apply("Свифт юай, си плюс плюс и MySwiftUI") == "SwiftUI, C++ и MySwiftUI")
    #expect(words.prompt(.init()).hasPrefix("<digits><nofiller><noverbatim>"))
    #expect(DictationStyle(digits: false, fillers: true, repeats: true).tokens == "<nodigits><filler><verbatim>")
}
