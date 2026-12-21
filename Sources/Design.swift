import SwiftUI

enum Theme: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark"
    var scheme: ColorScheme? { self == .system ? nil : self == .dark ? .dark : .light }
}

extension Color {
    static let rail = adaptive(0xf4f3ef, 0x212121)
    static let paper = adaptive(0xfffefa, 0x1b1b1b)
    static let inset = adaptive(0xf8f7f3, 0x212121)
    static let ink = adaptive(0x252420, 0xeceae5)
    static let muted = adaptive(0x6d6a64, 0xa6a39f)
    static let line = adaptive(0xe4e2dc, 0x323231)
    static let selected = adaptive(0xe6e4dd, 0x30302f)
    static let plum = adaptive(0x704094, 0xdbb5eb)
    static let plumWash = adaptive(0xeee5f5, 0x3e2b46)
    static let apricot = Color(red: 1, green: 0.67, blue: 0.29)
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
        Image(.pigeonMark).renderingMode(.template).resizable().scaledToFit()
            .foregroundStyle(Color.ink).accessibilityHidden(true)
    }
}

struct ActionLabel: View {
    let title: String, symbol: String
    var body: some View {
        HStack(spacing: 7) {
            if !symbol.isEmpty { Image(systemName: symbol).font(.system(size: 13, weight: .medium)) }
            Text(title)
        }.font(.custom("AvenirNext-Medium", size: 14))
            .padding(.horizontal, 16).frame(height: 36).foregroundStyle(Color.paper)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: 8))
    }
}

struct Keycap: View {
    let key: String
    var body: some View {
        Text(key).lineLimit(1).minimumScaleFactor(0.8).font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Color.ink)
            .padding(.horizontal, 7).frame(minWidth: 27, minHeight: 23)
            .background(Color.paper, in: RoundedRectangle(cornerRadius: 5))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.ink.opacity(0.2)))
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased()).font(.custom("AvenirNext-DemiBold", size: 12))
            .tracking(0.8).foregroundStyle(Color.muted).accessibilityAddTraits(.isHeader)
    }
}

struct Hairline: View {
    var body: some View { Rectangle().fill(Color.line).frame(height: 1) }
}

extension View {
    func surface(_ fill: Color = .inset) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        return background(fill, in: shape).clipShape(shape)
            .overlay(shape.strokeBorder(Color.line).allowsHitTesting(false))
    }

    func pageTitle() -> some View {
        font(.custom("AvenirNext-DemiBold", size: 24)).tracking(-0.55)
            .frame(height: 32).accessibilityAddTraits(.isHeader)
    }
}

struct IconButton: View {
    let icon: String, title: String
    var action: () -> Void
    @State private var hover = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15, weight: .medium))
                .contentTransition(reduce ? .opacity : .symbolEffect(.replace))
                .foregroundStyle(hover ? Color.ink : Color.ink.opacity(0.83)).frame(width: 32, height: 32)
                .background(Color.ink.opacity(hover ? 0.08 : 0), in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }.buttonStyle(PressStyle())
            .animation(.easeOut(duration: 0.12), value: hover)
            .onHover { hover = $0 }.help(title).accessibilityLabel(title)
    }
}

// Draw the navigation glyphs on the same 18 pt grid, including at 1×.
struct NavigationGlyph: View {
    let item: Page
    var body: some View {
        Group {
            switch item {
            case .preferences, .help:
                Image(systemName: item == .preferences ? "gearshape" : "questionmark.circle")
                    .font(.system(size: 16, weight: .medium))
            default:
                Path { path in
                    func line(_ points: [CGPoint]) {
                        path.addLines(points)
                    }
                    func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
                        path.addRoundedRect(in: CGRect(x: x, y: y, width: width, height: height),
                                            cornerSize: CGSize(width: 1.2, height: 1.2))
                    }
                    switch item {
                    case .home:
                        for x in [CGFloat(2), 10.5] {
                            for y in [CGFloat(2), 10.5] { box(x, y, 5.5, 5.5) }
                        }
                    case .history:
                        path.addArc(center: CGPoint(x: 9, y: 9), radius: 7, startAngle: .degrees(200),
                                    endAngle: .degrees(505), clockwise: false)
                        line([.init(x: 2, y: 3), .init(x: 2, y: 7), .init(x: 6, y: 7)])
                        line([.init(x: 9, y: 5.5), .init(x: 9, y: 9.5), .init(x: 12, y: 11)])
                    case .insights:
                        line([.init(x: 2, y: 2), .init(x: 2, y: 16), .init(x: 16, y: 16)])
                        box(5.5, 6.5, 3.2, 6)
                        box(12, 3, 3.2, 9.5)
                    case .dictionary:
                        line([.init(x: 10.5, y: 2), .init(x: 4, y: 2), .init(x: 4, y: 16),
                              .init(x: 14.5, y: 16), .init(x: 14.5, y: 6), .init(x: 10.5, y: 2),
                              .init(x: 10.5, y: 6), .init(x: 14, y: 6)])
                        line([.init(x: 7, y: 9), .init(x: 11.5, y: 9)])
                        line([.init(x: 7, y: 12), .init(x: 10, y: 12)])
                    case .style:
                        line([.init(x: 2, y: 4), .init(x: 11, y: 4)])
                        line([.init(x: 6.5, y: 4), .init(x: 6.5, y: 15)])
                        line([.init(x: 10, y: 8), .init(x: 16, y: 8)])
                        line([.init(x: 13, y: 8), .init(x: 13, y: 15)])
                    default: break
                    }
                }.stroke(style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }
        }.frame(width: 18, height: 18).accessibilityHidden(true)
    }
}
