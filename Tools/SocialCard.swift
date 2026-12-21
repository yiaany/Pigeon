import AppKit

// GitHub's 2:1 sharing card, using the same two vector and template assets as the app.
let canvas = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1280, pixelsHigh: 640,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: canvas)
let ctx = NSGraphicsContext.current!.cgContext
ctx.interpolationQuality = .high
let paper = NSColor(srgbRed: 0.98, green: 0.97, blue: 0.94, alpha: 1)
let ink = NSColor(srgbRed: 0.098, green: 0.095, blue: 0.11, alpha: 1)
let lilac = NSColor(srgbRed: 0.82, green: 0.74, blue: 0.98, alpha: 1)
let gold = NSColor(srgbRed: 1, green: 0.69, blue: 0.32, alpha: 1)
let bounds = NSRect(x: 0, y: 0, width: 1280, height: 640)
ink.setFill()
bounds.fill()

func mask(_ path: String, rect: NSRect, color: NSColor) {
    let image = NSImage(contentsOfFile: "Sources/Assets.xcassets/" + path)!
    var proposed = rect
    let bitmap = image.cgImage(forProposedRect: &proposed, context: .current, hints: nil)!
    ctx.saveGState()
    ctx.clip(to: rect, mask: bitmap)
    ctx.setFillColor(color.cgColor)
    ctx.fill(rect)
    ctx.restoreGState()
}
func label(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, tracking: CGFloat, color: NSColor, weight: NSFont.Weight) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .kern: tracking, .foregroundColor: color
    ]
    NSAttributedString(string: text, attributes: attrs).draw(at: CGPoint(x: x, y: y))
}

let circle = NSRect(x: 692, y: 78, width: 484, height: 484)
for i in 1...8 {
    let expansion = CGFloat(i * 26)
    let path = NSBezierPath(ovalIn: circle.insetBy(dx: -expansion, dy: -expansion))
    lilac.withAlphaComponent(0.21 - CGFloat(i) * 0.024).setStroke()
    path.lineWidth = 1.3
    path.stroke()
}
let gradient = NSGradient(starting: lilac, ending: NSColor(srgbRed: 0.95, green: 0.89, blue: 1, alpha: 1))!
gradient.draw(in: NSBezierPath(ovalIn: circle), angle: 60)
mask("PigeonMark.imageset/PigeonMark.png", rect: NSRect(x: 715, y: 126, width: 428, height: 428), color: ink)
let sound = NSBezierPath(roundedRect: NSRect(x: 913, y: 98, width: 265, height: 98), xRadius: 49, yRadius: 49)
ctx.saveGState()
ctx.setShadow(offset: .init(width: 0, height: -8), blur: 22, color: NSColor.black.withAlphaComponent(0.25).cgColor)
gold.setFill()
sound.fill()
ctx.restoreGState()
for (i, h) in [9, 15, 24, 44, 22, 12, 27, 53, 31, 16, 24, 42, 25, 14, 8].enumerated() {
    ink.setFill()
    NSBezierPath(roundedRect: NSRect(x: 945 + i * 14, y: 147 - h/2, width: 6, height: h), xRadius: 3, yRadius: 3).fill()
}

mask("Wordmark.imageset/Wordmark.svg", rect: NSRect(x: 78, y: 420, width: 420, height: 123), color: paper)
label("Offline dictation", x: 79, y: 279, size: 66, tracking: -2.5, color: paper, weight: .medium)
label("for your Mac.", x: 79, y: 206, size: 66, tracking: -2.5, color: paper, weight: .medium)
label("APPLE SILICON   /   MULTILINGUAL", x: 83, y: 103, size: 20, tracking: 2, color: lilac, weight: .semibold)
NSGraphicsContext.restoreGraphicsState()
try canvas.representation(using: .png, properties: [:])!.write(to: URL(filePath: "docs/media/social.png"))
