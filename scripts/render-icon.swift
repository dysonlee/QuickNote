// Renders the 1024×1024 QuickTab app icon to the PNG path given as the first argument.
// Usage: swift scripts/render-icon.swift out.png
import AppKit

private let canvas: CGFloat = 1024
/// Apple's macOS icon grid: the rounded square is 824pt inside a 1024pt canvas.
private let squircle = CGRect(x: 100, y: 100, width: 824, height: 824)
private let squircleRadius: CGFloat = 185

private func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

private func white(_ alpha: CGFloat) -> CGColor { CGColor(gray: 1, alpha: alpha) }
private func black(_ alpha: CGFloat) -> CGColor { CGColor(gray: 0, alpha: alpha) }

private func roundedPath(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

private func fill(_ ctx: CGContext, _ rect: CGRect, radius: CGFloat, _ fillColor: CGColor) {
    ctx.addPath(roundedPath(rect, radius))
    ctx.setFillColor(fillColor)
    ctx.fillPath()
}

private func stroke(_ ctx: CGContext, _ rect: CGRect, radius: CGFloat, _ strokeColor: CGColor, width: CGFloat) {
    let inset = rect.insetBy(dx: width / 2, dy: width / 2)
    ctx.addPath(roundedPath(inset, radius - width / 2))
    ctx.setStrokeColor(strokeColor)
    ctx.setLineWidth(width)
    ctx.strokePath()
}

private func linearGradient(_ ctx: CGContext, _ colors: [CGColor], from: CGPoint, to: CGPoint) {
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: nil)!
    ctx.drawLinearGradient(gradient, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

private func glow(_ ctx: CGContext, center: CGPoint, radius: CGFloat, _ glowColor: CGColor) {
    let clear = glowColor.copy(alpha: 0)!
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [glowColor, clear] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
}

/// Dark "frosted black glass" background with soft wallpaper colours bleeding through.
private func drawBackground(_ ctx: CGContext) {
    ctx.saveGState()
    ctx.addPath(roundedPath(squircle, squircleRadius))
    ctx.clip()
    linearGradient(ctx, [color(0x2E3140), color(0x0D0E13)], from: CGPoint(x: 0, y: squircle.maxY), to: CGPoint(x: 0, y: squircle.minY))
    glow(ctx, center: CGPoint(x: 260, y: 860), radius: 460, color(0x8A5CF6, 0.7))
    glow(ctx, center: CGPoint(x: 860, y: 720), radius: 420, color(0xF0506E, 0.55))
    glow(ctx, center: CGPoint(x: 380, y: 160), radius: 480, color(0x2FBF71, 0.5))
    ctx.setFillColor(black(0.42))
    ctx.fill(squircle)
    ctx.restoreGState()
    stroke(ctx, squircle, radius: squircleRadius, white(0.14), width: 4)
}

private struct Tile {
    let accent: UInt32
    let selected: Bool
}

/// The switcher panel: three window tiles, the middle one selected.
private func drawPanel(_ ctx: CGContext, frame: CGRect) {
    fill(ctx, frame, radius: 46, black(0.38))
    stroke(ctx, frame, radius: 46, white(0.18), width: 3)

    let tiles = [Tile(accent: 0x3B82F6, selected: false), Tile(accent: 0xF59E0B, selected: true), Tile(accent: 0x22C55E, selected: false)]
    let padding: CGFloat = 24
    let spacing: CGFloat = 14
    let tileWidth = (frame.width - 2 * padding - CGFloat(tiles.count - 1) * spacing) / CGFloat(tiles.count)
    let tileHeight = frame.height - 2 * padding

    for (index, tile) in tiles.enumerated() {
        let rect = CGRect(
            x: frame.minX + padding + CGFloat(index) * (tileWidth + spacing),
            y: frame.minY + padding,
            width: tileWidth,
            height: tileHeight
        )
        drawTile(ctx, rect: rect, tile: tile)
    }
}

private func drawTile(_ ctx: CGContext, rect: CGRect, tile: Tile) {
    if tile.selected {
        fill(ctx, rect, radius: 28, white(0.22))
    }
    let contentAlpha: CGFloat = tile.selected ? 1 : 0.62

    // Header: app icon dot + title bar.
    let iconRadius: CGFloat = 17
    let headerY = rect.maxY - 44
    ctx.setFillColor(color(tile.accent, contentAlpha))
    ctx.fillEllipse(in: CGRect(x: rect.minX + 22, y: headerY - iconRadius, width: iconRadius * 2, height: iconRadius * 2))
    fill(ctx, CGRect(x: rect.minX + 66, y: headerY - 8, width: rect.width - 92, height: 16), radius: 8, white(0.75 * contentAlpha))

    // Window thumbnail.
    let thumb = CGRect(x: rect.minX + 18, y: rect.minY + 18, width: rect.width - 36, height: rect.height - 100)
    ctx.saveGState()
    ctx.addPath(roundedPath(thumb, 14))
    ctx.clip()
    linearGradient(ctx, [white(0.95 * contentAlpha), white(0.78 * contentAlpha)], from: CGPoint(x: 0, y: thumb.maxY), to: CGPoint(x: 0, y: thumb.minY))
    // Title strip and a few "text lines" inside the window.
    ctx.setFillColor(color(tile.accent, 0.85 * contentAlpha))
    ctx.fill(CGRect(x: thumb.minX, y: thumb.maxY - 26, width: thumb.width, height: 26))
    let lineWidths: [CGFloat] = [0.78, 0.6, 0.7, 0.45]
    for (line, fraction) in lineWidths.enumerated() {
        let y = thumb.maxY - 62 - CGFloat(line) * 30
        fill(ctx, CGRect(x: thumb.minX + 16, y: y, width: (thumb.width - 32) * fraction, height: 12), radius: 6, black(0.16 * contentAlpha))
    }
    ctx.restoreGState()
}

/// The ⌥ and ⇥ keycaps below the panel.
private func drawKeycaps(_ ctx: CGContext, centerX: CGFloat, y: CGFloat) {
    let size = CGSize(width: 156, height: 112)
    let gap: CGFloat = 28
    let symbols = ["⌥", "⇥"]
    let startX = centerX - (size.width * 2 + gap) / 2
    let font = NSFont.systemFont(ofSize: 70, weight: .semibold)
    let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor(white: 1, alpha: 0.92)]

    for (index, symbol) in symbols.enumerated() {
        let rect = CGRect(x: startX + CGFloat(index) * (size.width + gap), y: y, width: size.width, height: size.height)
        fill(ctx, rect.offsetBy(dx: 0, dy: -6), radius: 26, black(0.35))
        fill(ctx, rect, radius: 26, white(0.16))
        stroke(ctx, rect, radius: 26, white(0.24), width: 3)

        let text = NSAttributedString(string: symbol, attributes: attributes)
        let textSize = text.size()
        text.draw(at: CGPoint(x: rect.midX - textSize.width / 2, y: rect.midY - textSize.height / 2))
    }
}

private func renderIcon(to url: URL) throws {
    let pixels = Int(canvas)
    guard let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "render-icon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot create bitmap context"])
    }
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

    drawBackground(ctx)
    let panel = CGRect(x: 162, y: 430, width: 700, height: 330)
    drawPanel(ctx, frame: panel)
    drawKeycaps(ctx, centerX: canvas / 2, y: 262)

    guard let image = ctx.makeImage(),
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else {
        throw NSError(domain: "render-icon", code: 2, userInfo: [NSLocalizedDescriptionKey: "Cannot encode PNG"])
    }
    try png.write(to: url)
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: render-icon.swift <out.png>\n".data(using: .utf8)!)
    exit(64)
}
do {
    try renderIcon(to: URL(fileURLWithPath: CommandLine.arguments[1]))
} catch {
    FileHandle.standardError.write("render-icon failed: \(error)\n".data(using: .utf8)!)
    exit(1)
}
