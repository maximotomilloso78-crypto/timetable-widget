// Draws the app icon (a tiny week grid) into an .iconset folder.
// Usage: swift Scripts/make_icon.swift build/AppIcon.iconset
import AppKit

let outDir = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "AppIcon.iconset", isDirectory: true)
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

/// Draws on a 1024×1024 canvas with a top-left origin.
func draw(_ ctx: CGContext) {
    // Squircle-ish body inside Apple's 824pt icon grid.
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let bodyPath = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.22))
    ctx.addPath(bodyPath)
    ctx.setFillColor(rgb(0xFFFFFF))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [rgb(0xFFFFFF), rgb(0xEEF0F5)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])

    // Hour lines.
    ctx.setStrokeColor(rgb(0x1C2230, 0.06))
    ctx.setLineWidth(4)
    for y in stride(from: 250, through: 800, by: 110) {
        ctx.move(to: CGPoint(x: 160, y: y))
        ctx.addLine(to: CGPoint(x: 864, y: y))
    }
    ctx.strokePath()

    // Class blocks: (column x, top, bottom, color).
    let colW: CGFloat = 196, gap: CGFloat = 34
    let x0: CGFloat = 512 - (colW * 3 + gap * 2) / 2
    let blocks: [(Int, CGFloat, CGFloat, UInt32)] = [
        (0, 230, 450, 0x4C8DF6), (0, 490, 640, 0x46B37B),
        (1, 300, 430, 0xF0913A), (1, 470, 760, 0x7B6CF6),
        (2, 210, 380, 0x33AFC0), (2, 560, 790, 0xE8618C),
    ]
    for (col, top, bottom, color) in blocks {
        let rect = CGRect(x: x0 + CGFloat(col) * (colW + gap), y: top, width: colW, height: bottom - top)
        let path = CGPath(roundedRect: rect, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.setFillColor(rgb(color, 0.24))
        ctx.fill(rect)
        ctx.setFillColor(rgb(color))
        ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: 22, height: rect.height))
        ctx.restoreGState()
    }

    // "Now" line.
    let nowY: CGFloat = 462
    ctx.setStrokeColor(rgb(0xED4F45))
    ctx.setLineWidth(10)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: x0 + 10, y: nowY))
    ctx.addLine(to: CGPoint(x: 1024 - x0 - 10, y: nowY))
    ctx.strokePath()
    ctx.setFillColor(rgb(0xED4F45))
    ctx.fillEllipse(in: CGRect(x: x0 - 22, y: nowY - 24, width: 48, height: 48))
    ctx.restoreGState()
}

let variants: [(String, Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
]

for (name, px) in variants {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let s = CGFloat(px) / 1024
    ctx.translateBy(x: 0, y: CGFloat(px))
    ctx.scaleBy(x: s, y: -s)
    draw(ctx)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent("\(name).png"))
}
print("✓ wrote \(variants.count) icon sizes to \(outDir.path)")
