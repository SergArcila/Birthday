// Renders the Birthday app icon (gift) and the earlier concepts with CoreGraphics, no external assets.
// Usage: swift Tools/AppIcon/render.swift <outdir>   then copy gift-{light,dark,tinted}.png into AppIcon.appiconset
//        swift Tools/AppIcon/render.swift <outdir> alternates   → the Birthday Pro alternate icons + previews
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let S: CGFloat = 1024
let cs = CGColorSpace(name: CGColorSpace.displayP3)!

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [CGFloat((hex >> 16) & 0xFF) / 255,
                                         CGFloat((hex >> 8) & 0xFF) / 255,
                                         CGFloat(hex & 0xFF) / 255, a])!
}

let pink = rgb(0xFF375F), orange = rgb(0xFF9F0A), purple = rgb(0xBF5AF2),
    yellow = rgb(0xFFD60A), white = rgb(0xFFFFFF), deepPink = rgb(0xE3204A)

enum Variant { case light, dark, tinted }

/// Colors of the light (default) icon background and ribbon. Alternate icons swap these.
struct Palette {
    var gradient: [CGColor]
    var glow1: UInt32, glow2: UInt32
    var ribbon: CGColor
    var darkTop: UInt32, darkBottom: UInt32
}
let sunsetPalette = Palette(gradient: [pink, rgb(0xFF5A4E), orange], glow1: 0xBF5AF2, glow2: 0xFFD60A,
                            ribbon: deepPink, darkTop: 0x2A0E1A, darkBottom: 0x120610)
var palette = sunsetPalette

func makeContext(_ size: CGFloat = S) -> CGContext {
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                        space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!   // App Store: no alpha
    ctx.translateBy(x: 0, y: size); ctx.scaleBy(x: 1, y: -1)   // y-down
    return ctx
}

func save(_ image: CGImage, _ path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

/// Warm mesh-like background matching the app's hero card.
func background(_ ctx: CGContext, _ v: Variant) {
    switch v {
    case .light:
        let g = CGGradient(colorsSpace: cs, colors: palette.gradient as CFArray, locations: [0, 0.55, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: S, y: S), options: [])
        // purple glow bottom-left, yellow glow top-right
        let glow1 = CGGradient(colorsSpace: cs, colors: [rgb(palette.glow1, 0.85), rgb(palette.glow1, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow1, startCenter: CGPoint(x: 80, y: 980), startRadius: 0,
                               endCenter: CGPoint(x: 80, y: 980), endRadius: 620, options: [])
        let glow2 = CGGradient(colorsSpace: cs, colors: [rgb(palette.glow2, 0.55), rgb(palette.glow2, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow2, startCenter: CGPoint(x: 1000, y: 40), startRadius: 0,
                               endCenter: CGPoint(x: 1000, y: 40), endRadius: 520, options: [])
    case .dark:
        let g = CGGradient(colorsSpace: cs, colors: [rgb(palette.darkTop), rgb(palette.darkBottom)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: .zero, end: CGPoint(x: S, y: S), options: [])
    case .tinted:
        ctx.setFillColor(rgb(0x000000)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
    }
}

/// Foreground fill: white on the colorful icon, pink on dark, light gray for the tinted (grayscale) icon.
func ink(_ v: Variant) -> CGColor { v == .light ? white : v == .dark ? pink : rgb(0xF2F2F2) }
func accent(_ v: Variant) -> CGColor { v == .light ? palette.ribbon : v == .dark ? orange : rgb(0x7A7A7A) }

func softShadow(_ ctx: CGContext, _ v: Variant) {
    if v == .light { ctx.setShadow(offset: CGSize(width: 0, height: 18), blur: 40, color: rgb(0x8A0F2E, 0.35)) }
}

// MARK: - A: Gift

func drawGift(_ ctx: CGContext, _ v: Variant) {
    ctx.saveGState(); softShadow(ctx, v)
    ctx.setFillColor(ink(v))
    // bow loops
    for (cx, angle) in [(CGFloat(404), CGFloat(-0.42)), (CGFloat(620), CGFloat(0.42))] {
        ctx.saveGState()
        ctx.translateBy(x: cx, y: 300); ctx.rotate(by: angle)
        let loop = CGMutablePath()
        loop.addEllipse(in: CGRect(x: -128, y: -76, width: 256, height: 152))
        loop.addEllipse(in: CGRect(x: -62, y: -26, width: 124, height: 52))   // hole (even-odd)
        ctx.addPath(loop); ctx.fillPath(using: .evenOdd)
        ctx.restoreGState()
    }
    // lid + body
    ctx.addPath(CGPath(roundedRect: CGRect(x: 222, y: 372, width: 580, height: 126), cornerWidth: 34, cornerHeight: 34, transform: nil))
    ctx.addPath(CGPath(roundedRect: CGRect(x: 262, y: 518, width: 500, height: 300), cornerWidth: 40, cornerHeight: 40, transform: nil))
    ctx.fillPath()
    ctx.restoreGState()
    // ribbon
    ctx.setFillColor(accent(v))
    ctx.fill(CGRect(x: 478, y: 372, width: 68, height: 126))
    ctx.fill(CGRect(x: 478, y: 518, width: 68, height: 300))
    ctx.fillEllipse(in: CGRect(x: 470, y: 296, width: 84, height: 84))
}

// MARK: - B: Balloon

func drawBalloon(_ ctx: CGContext, _ v: Variant) {
    // string
    let string = CGMutablePath()
    string.move(to: CGPoint(x: 512, y: 700))
    string.addCurve(to: CGPoint(x: 500, y: 900), control1: CGPoint(x: 560, y: 760), control2: CGPoint(x: 450, y: 830))
    ctx.setStrokeColor(ink(v)); ctx.setLineWidth(14); ctx.setLineCap(.round)
    ctx.addPath(string); ctx.strokePath()

    ctx.saveGState(); softShadow(ctx, v)
    ctx.setFillColor(ink(v))
    // balloon body (slightly egg shaped)
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 512, y: 150))
    body.addCurve(to: CGPoint(x: 762, y: 420), control1: CGPoint(x: 670, y: 150), control2: CGPoint(x: 762, y: 270))
    body.addCurve(to: CGPoint(x: 512, y: 680), control1: CGPoint(x: 762, y: 570), control2: CGPoint(x: 620, y: 680))
    body.addCurve(to: CGPoint(x: 262, y: 420), control1: CGPoint(x: 404, y: 680), control2: CGPoint(x: 262, y: 570))
    body.addCurve(to: CGPoint(x: 512, y: 150), control1: CGPoint(x: 262, y: 270), control2: CGPoint(x: 354, y: 150))
    ctx.addPath(body); ctx.fillPath()
    // knot
    let knot = CGMutablePath()
    knot.move(to: CGPoint(x: 512, y: 668)); knot.addLine(to: CGPoint(x: 545, y: 712)); knot.addLine(to: CGPoint(x: 479, y: 712)); knot.closeSubpath()
    ctx.addPath(knot); ctx.fillPath()
    ctx.restoreGState()
    // highlight
    ctx.saveGState()
    ctx.translateBy(x: 400, y: 300); ctx.rotate(by: -0.5)
    ctx.setFillColor(v == .light ? rgb(0xFFD1DC) : v == .dark ? rgb(0xFF8FA8) : rgb(0xFFFFFF))
    ctx.fillEllipse(in: CGRect(x: -38, y: -70, width: 76, height: 140))
    ctx.restoreGState()
    // confetti
    let dots: [(CGFloat, CGFloat, CGFloat)] = [(200, 230, 26), (830, 300, 22), (790, 700, 30), (230, 640, 20), (860, 520, 14), (170, 450, 14)]
    for (x, y, r) in dots {
        ctx.setFillColor(v == .light ? (r > 21 ? yellow : white) : v == .dark ? (r > 21 ? yellow : orange) : rgb(0xBDBDBD))
        ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }
}

// MARK: - C: Candle

func drawCandle(_ ctx: CGContext, _ v: Variant) {
    // flame glow
    if v != .tinted {
        let glow = CGGradient(colorsSpace: cs, colors: [rgb(0xFFE066, 0.7), rgb(0xFFE066, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 300), startRadius: 0,
                               endCenter: CGPoint(x: 512, y: 300), endRadius: 300, options: [])
    }
    // candle body with stripes
    let body = CGPath(roundedRect: CGRect(x: 432, y: 440, width: 160, height: 420), cornerWidth: 34, cornerHeight: 34, transform: nil)
    ctx.saveGState(); softShadow(ctx, v)
    ctx.setFillColor(ink(v)); ctx.addPath(body); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(body); ctx.clip()
    ctx.setFillColor(accent(v))
    for i in stride(from: -2, through: 8, by: 1) {
        let y = 440 + CGFloat(i) * 80
        let stripe = CGMutablePath()
        stripe.move(to: CGPoint(x: 400, y: y)); stripe.addLine(to: CGPoint(x: 640, y: y - 110))
        stripe.addLine(to: CGPoint(x: 640, y: y - 80)); stripe.addLine(to: CGPoint(x: 400, y: y + 30)); stripe.closeSubpath()
        ctx.addPath(stripe); ctx.fillPath()
    }
    ctx.restoreGState()
    // wick
    ctx.setStrokeColor(v == .tinted ? rgb(0xBDBDBD) : rgb(0x5A2A1A)); ctx.setLineWidth(12); ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: 512, y: 440)); ctx.addLine(to: CGPoint(x: 512, y: 400)); ctx.strokePath()
    // flame (teardrop)
    func flame(_ scale: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let top = CGPoint(x: 512, y: 395 - 230 * scale), bottom = CGPoint(x: 512, y: 395)
        let w = 85 * scale
        p.move(to: top)
        p.addCurve(to: bottom, control1: CGPoint(x: 512 + w * 1.4, y: top.y + 120 * scale), control2: CGPoint(x: 512 + w, y: bottom.y))
        p.addCurve(to: top, control1: CGPoint(x: 512 - w, y: bottom.y), control2: CGPoint(x: 512 - w * 1.4, y: top.y + 120 * scale))
        return p
    }
    ctx.setFillColor(v == .tinted ? rgb(0xFFFFFF) : yellow); ctx.addPath(flame(1)); ctx.fillPath()
    ctx.setFillColor(v == .tinted ? rgb(0x9A9A9A) : rgb(0xFFF6D5)); ctx.addPath(flame(0.5)); ctx.fillPath()
}

// MARK: - Render

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

/// Small square preview (no mask; the app rounds it) for the in-app icon picker.
func savePreview(_ image: CGImage, _ path: String, size: CGFloat = 240) {
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                        space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    save(ctx.makeImage()!, path)
}

if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "alternates" {
    let ocean = Palette(gradient: [rgb(0x0A84FF), rgb(0x30A8D8), rgb(0x40C8E0)], glow1: 0x5E5CE6, glow2: 0x66D4CF,
                        ribbon: rgb(0x0A4FC4), darkTop: 0x0A1A2E, darkBottom: 0x050C16)
    let midnight = Palette(gradient: [rgb(0x2B1B5E), rgb(0x3A2A8C), rgb(0x5E5CE6)], glow1: 0xBF5AF2, glow2: 0x64D2FF,
                           ribbon: pink, darkTop: 0x16102E, darkBottom: 0x0A0716)
    let alternates: [(String, Palette, (CGContext, Variant) -> Void)] = [
        ("Balloon", sunsetPalette, drawBalloon), ("Candle", sunsetPalette, drawCandle),
        ("Ocean", ocean, drawGift), ("Midnight", midnight, drawGift),
    ]
    for (name, pal, draw) in alternates {
        palette = pal
        for v in [Variant.light, .dark, .tinted] {
            let ctx = makeContext()
            background(ctx, v)
            draw(ctx, v)
            let img = ctx.makeImage()!
            save(img, "\(out)/\(name)-\(v).png")
            if v == .light { savePreview(img, "\(out)/\(name)-preview.png") }
        }
    }
    palette = sunsetPalette
    let ctx = makeContext(); background(ctx, .light); drawGift(ctx, .light)
    savePreview(ctx.makeImage()!, "\(out)/Default-preview.png")
    print("ok")
    exit(0)
}
let designs: [(String, (CGContext, Variant) -> Void)] = [("gift", drawGift), ("balloon", drawBalloon), ("candle", drawCandle)]
var previews: [CGImage] = []
for (name, draw) in designs {
    for v in [Variant.light, .dark, .tinted] {
        let ctx = makeContext()
        background(ctx, v)
        draw(ctx, v)
        let img = ctx.makeImage()!
        save(img, "\(out)/\(name)-\(v).png")
        if v == .light { previews.append(img) }
    }
}

// Preview sheet: the three light icons with the iOS rounded mask, side by side.
let tile: CGFloat = 360, gap: CGFloat = 60
let sheetW = tile * 3 + gap * 4, sheetH = tile + gap * 2
let sheet = CGContext(data: nil, width: Int(sheetW), height: Int(sheetH), bitsPerComponent: 8, bytesPerRow: 0,
                      space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
sheet.setFillColor(rgb(0xF2F2F7)); sheet.fill(CGRect(x: 0, y: 0, width: sheetW, height: sheetH))
for (i, img) in previews.enumerated() {
    let r = CGRect(x: gap + CGFloat(i) * (tile + gap), y: gap, width: tile, height: tile)
    sheet.saveGState()
    sheet.addPath(CGPath(roundedRect: r, cornerWidth: tile * 0.2237, cornerHeight: tile * 0.2237, transform: nil))
    sheet.clip(); sheet.draw(img, in: r)
    sheet.restoreGState()
}
save(sheet.makeImage()!, "\(out)/preview.png")
print("ok")
