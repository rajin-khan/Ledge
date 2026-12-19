// Run with Scripts/icon.sh. Coordinates are in a 1024-point, bottom-left canvas.
import AppKit

func ink(_ rgb: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
        blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}

func render(_ size: Int) throws -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 16, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bitmapFormat: [.sixteenBitLittleEndian], bytesPerRow: 0, bitsPerPixel: 64)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    defer { NSGraphicsContext.current = nil }
    let ctx = NSGraphicsContext.current!.cgContext
    let factor = CGFloat(size) / 1024
    ctx.scaleBy(x: factor, y: factor)

    func cast(_ path: NSBezierPath, _ drop: CGFloat, _ blur: CGFloat, _ alpha: CGFloat) {
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -drop * factor), blur: blur * factor,
            color: ink(0x0D0929, alpha).cgColor)
        ink(0x100929).setFill()
        path.fill()
        ctx.restoreGState()
    }
    func shade(_ path: NSBezierPath, _ colors: [Int], _ angle: CGFloat) {
        NSGradient(colors: colors.map { ink($0) })!.draw(in: path, angle: angle)
    }
    let tile = NSBezierPath(
        roundedRect: NSRect(x: 96, y: 96, width: 832, height: 832), xRadius: 188, yRadius: 188)
    cast(tile, 13, 21, 0.24)
    shade(tile, [0xD7DAE1, 0xF5F6FA, 0xFFFFFF], 90)
    ctx.saveGState()
    tile.addClip()
    ink(0x9FABB9, 0.24).setStroke()
    tile.lineWidth = 6
    tile.stroke()
    ctx.restoreGState()

    func pad(_ y: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: NSRect(x: 185, y: y, width: 654, height: 492), xRadius: 86, yRadius: 86)
    }
    cast(pad(245), 15, 20, 0.19)
    shade(pad(245), [0xA6ADB7, 0xCFD5DD, 0xF4F6F9], 90)
    shade(pad(264), [0xDFE7F0, 0xFAFCFF], 90)
    ink(0xA4AEBE, 0.72).setStroke()
    let rim = pad(264)
    rim.lineWidth = size < 64 ? 13 : 4
    rim.stroke()
    let lip = NSBezierPath(
        roundedRect: NSRect(x: 192, y: 271, width: 640, height: 478), xRadius: 80, yRadius: 80)
    ink(0xFFFFFF, 0.8).setStroke()
    lip.lineWidth = 9
    lip.stroke()

    // Increase the smile stroke at small Finder sizes.
    let graphite = ink(0x343948)
    for x: CGFloat in [398, 626] {
        graphite.setFill()
        NSBezierPath(roundedRect: NSRect(x: x - 24, y: 502, width: 48, height: 75), xRadius: 24, yRadius: 24)
            .fill()
        ink(0xFFA9A4, 0.87).setFill()
        let cheek = x < 500 ? x - 48 : x + 48
        NSBezierPath(ovalIn: NSRect(x: cheek - 41, y: 442, width: 82, height: 40)).fill()
    }
    graphite.setStroke()
    let smile = NSBezierPath()
    smile.move(to: NSPoint(x: 469, y: 490))
    smile.curve(
        to: NSPoint(x: 555, y: 490), controlPoint1: NSPoint(x: 484, y: 450),
        controlPoint2: NSPoint(x: 540, y: 450))
    smile.lineWidth = size < 64 ? 31 : 23
    smile.lineCapStyle = .round
    smile.stroke()

    let pixels = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    // Render gradients at 16 bits so the PNG encoder can compress adjacent flat colors.
    for row in 0..<size {
        let src = bitmap.bitmapData! + row * bitmap.bytesPerRow
        let dst = pixels.bitmapData! + row * pixels.bytesPerRow
        for i in 0..<(size * 4) { dst[i] = src[i * 2 + 1] }
    }
    return pixels.representation(using: .png, properties: [:])!
}

// Encode each PNG once per required icon type without relying on deprecated icon tooling.
func chunk(_ key: String, _ bytes: Data) -> Data {
    var result = Data(key.utf8)
    var length = UInt32(bytes.count + 8).bigEndian
    withUnsafeBytes(of: &length) { result.append(contentsOf: $0) }
    result.append(bytes)
    return result
}
var body = Data()
for (type, size) in [
    ("icp4", 16), ("icp5", 32), ("icp6", 64), ("ic07", 128), ("ic08", 256), ("ic09", 512), ("ic10", 1024),
    ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512),
] {
    let bytes = try render(size)
    if size == 256 { try bytes.write(to: URL(fileURLWithPath: "Docs/Images/Icon.png")) }
    body.append(chunk(type, bytes))
}
try chunk("icns", body).write(to: URL(fileURLWithPath: "Resources/Ledge.icns"))
