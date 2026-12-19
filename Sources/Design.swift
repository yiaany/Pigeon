import SwiftUI

enum Theme: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark"
    var scheme: ColorScheme? { self == .system ? nil : self == .dark ? .dark : .light }
}

extension Color {
    static let honey = Color(red: 1, green: 0.737, blue: 0.348)
    static let rail = adaptive(0xf2f1ed, 0x232322)
    static let paper = adaptive(0xfdfcf9, 0x191918)
    static let inset = adaptive(0xf4f3ef, 0x242423)
    static let ink = adaptive(0x211f1c, 0xf8f7f3)
    static let muted = adaptive(0x65635f, 0xb5b3ad)
    static let line = adaptive(0xe5e3dd, 0x343432)
    static let highlight = adaptive(0x965500, 0xffc073)
    static let mintInk = adaptive(0x247451, 0x86d8b7)
    static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let rgb = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}

struct Mark: View {
    var body: some View {
        HStack(spacing: 2.4) {
            ForEach(Array([11, 21, 14, 24, 10].enumerated()), id: \.offset) { index, height in
                Capsule().fill(index == 3 ? Color.highlight : .ink).frame(width: 3.2, height: CGFloat(height))
            }
        }.rotationEffect(.degrees(9)).accessibilityHidden(true)
    }
}

struct ActionLabel: View {
    let title: String, symbol: String
    var body: some View {
        Label(title, systemImage: symbol).font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 17).frame(height: 37).foregroundStyle(Color(white: 0.1))
            .background(Color.honey, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct Keycap: View {
    let key: String
    var body: some View {
        Text(key).font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Color.ink)
            .padding(.horizontal, 8).frame(minWidth: 29, minHeight: 24)
            .background(Color.paper, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.ink.opacity(0.17)))
            .shadow(color: .black.opacity(0.12), radius: 0.5, y: 1)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.system(size: 15, weight: .semibold)) }
}

extension View {
    func surface() -> some View {
        background(Color.inset, in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Color.line, lineWidth: 0.8))
    }
}

struct IconButton: View {
    let icon: String, title: String
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).foregroundStyle(hover ? Color.ink : .muted).frame(width: 28, height: 28)
                .background(Color.ink.opacity(hover ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }.buttonStyle(PressStyle()).onHover { hover = $0 }.help(title).accessibilityLabel(title)
    }
}
