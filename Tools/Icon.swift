import AppKit

// Render the same five hand-set voice strokes as the sidebar at each native icon size.
let folder = URL.currentDirectory().appending(path: ".build/Wispr.iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let context = NSGraphicsContext.current!.cgContext
        let ratio = CGFloat(pixels) / 1024
        context.scaleBy(x: ratio, y: ratio)
        let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
        let shape = NSBezierPath(roundedRect: rect, xRadius: 192, yRadius: 192)
        context.saveGState()
        context.setShadow(offset: .init(width: 0, height: -14), blur: 22, color: NSColor.black.withAlphaComponent(0.35).cgColor)
        NSColor.black.setFill(); shape.fill()
        context.restoreGState()
        NSGradient(starting: NSColor(white: 0.1, alpha: 1), ending: NSColor(white: 0.23, alpha: 1))!.draw(in: shape, angle: 90)
        NSColor.white.withAlphaComponent(0.2).setStroke(); shape.lineWidth = 6; shape.stroke()
        context.translateBy(x: 512, y: 512); context.rotate(by: -.pi / 20)
        for (index, length) in [215, 408, 275, 464, 195].enumerated() {
            let bar = NSRect(x: (index - 2) * 114 - 34, y: -length / 2, width: 68, height: length)
            (index == 3 ? NSColor(srgbRed: 1, green: 0.737, blue: 0.348, alpha: 1) : NSColor.white).setFill()
            NSBezierPath(roundedRect: bar, xRadius: 34, yRadius: 34).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 1 ? "" : "@2x"
        try rep.representation(using: .png, properties: [:])!.write(to: folder.appending(path: "icon_\(size)x\(size)\(suffix).png"))
    }
}
