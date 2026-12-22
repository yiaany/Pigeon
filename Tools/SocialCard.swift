import AppKit

// Run python3 Tools/PixelArt.py first, then swift Tools/SocialCard.swift.
let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1280, pixelsHigh: 640,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
NSColor.white.setFill()
NSRect(x: 0, y: 0, width: 1280, height: 640).fill()

let wordmark = NSImage(contentsOfFile: "Sources/Assets.xcassets/Wordmark.imageset/Wordmark.svg")!
wordmark.draw(in: NSRect(x: 70, y: 383, width: 500, height: 146))
let bird = NSImage(contentsOfFile: ".build/card-art.svg")!
bird.draw(in: NSRect(x: 670, y: 96, width: 528, height: 448))

func line(_ text: String, _ y: CGFloat) {
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 74, weight: .semibold),
        .kern: -3.2, .foregroundColor: NSColor.black
    ]
    NSAttributedString(string: text, attributes: attributes).draw(at: CGPoint(x: 72, y: y))
}
line("Offline dictation", 243)
line("for Mac.", 163)
NSColor(srgbRed: 32/255, green: 76/255, blue: 1, alpha: 1).setFill()
for (i, h) in [1, 2, 4, 2, 1, 3, 5, 2, 1, 2, 1].enumerated() {
    NSRect(x: 77 + i * 14, y: 110 - h * 5, width: 9, height: h * 10).fill()
}
NSGraphicsContext.restoreGraphicsState()
try image.representation(using: .png, properties: [:])!.write(to: URL(filePath: "docs/media/social.png"))
