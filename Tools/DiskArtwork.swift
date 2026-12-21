import AppKit

// Draw the same installation card at Finder's two backing scales.
let mark = NSImage(contentsOfFile: "Sources/Assets.xcassets/Wordmark.imageset/Wordmark.svg")!
for scale in [1, 2] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 620 * scale, pixelsHigh: 370 * scale,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    let paper = NSColor(srgbRed: 0.962, green: 0.956, blue: 0.934, alpha: 1)
    let ink = NSColor(white: 0.12, alpha: 1)
    paper.setFill()
    NSRect(x: 0, y: 0, width: 620, height: 370).fill()
    mark.draw(in: NSRect(x: 230, y: 278, width: 160, height: 47))
    let caption = NSAttributedString(string: "Drag Pigeon into Applications", attributes: [
        .font: NSFont.systemFont(ofSize: 16, weight: .medium), .foregroundColor: ink])
    caption.draw(at: NSPoint(x: (620 - caption.size().width) / 2, y: 241))
    let path = NSBezierPath()
    path.move(to: NSPoint(x: 273, y: 144))
    path.line(to: NSPoint(x: 347, y: 144))
    path.move(to: NSPoint(x: 334, y: 157))
    path.line(to: NSPoint(x: 347, y: 144))
    path.line(to: NSPoint(x: 334, y: 131))
    path.lineWidth = 3
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    ink.setStroke()
    path.stroke()
    NSGraphicsContext.restoreGraphicsState()
    let suffix = scale == 1 ? "" : "@2x"
    let url = URL(filePath: ".build/distribution/install\(suffix).png")
    try bitmap.representation(using: .png, properties: [:])!.write(to: url)
}
