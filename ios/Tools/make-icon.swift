// Draws the app icon from the web favicon (public/favicon.svg): the figure hanging from the bar.
// Usage: swift ios/Tools/make-icon.swift <output folder>  →  icon.png, icon-dark.png, icon-tinted.png (1024 px)
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let lime = CGColor(srgbRed: 0xC8 / 255, green: 0xF5 / 255, blue: 0x3B / 255, alpha: 1)
let white = CGColor(gray: 1, alpha: 1)

/// The mark in favicon coordinates (viewBox 0.5 1.5 23 23.5); gaps are cut out so it works on any background.
func drawMark(_ c: CGContext, color: CGColor) {
    c.setLineCap(.round)
    c.setLineJoin(.round)
    func stroke(_ width: CGFloat, _ pts: [(CGFloat, CGFloat)], clear: Bool = false) {
        c.setBlendMode(clear ? .clear : .normal)
        c.setStrokeColor(color)
        c.setLineWidth(width)
        c.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
        pts.dropFirst().forEach { c.addLine(to: CGPoint(x: $0.0, y: $0.1)) }
        c.strokePath()
    }
    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, clear: Bool = false) {
        c.setBlendMode(clear ? .clear : .normal)
        c.setFillColor(color)
        c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }
    func bar(_ width: CGFloat, clear: Bool = false) {
        c.setBlendMode(clear ? .clear : .normal)
        c.setStrokeColor(color)
        c.setLineWidth(width)
        c.move(to: CGPoint(x: 2, y: 3.5))
        c.addQuadCurve(to: CGPoint(x: 22, y: 3.5), control: CGPoint(x: 12, y: 3.781))
        c.strokePath()
    }
    // Body: legs, torso, arms.
    stroke(2.5, [(11.15, 16.673), (10.58, 20.025), (10.046, 23.383)])
    stroke(2.5, [(12.85, 16.673), (13.506, 20.009), (13.642, 23.407)])
    stroke(3.6, [(12, 11.473), (12, 16.673)])
    stroke(2.2, [(10.3, 11.773), (7.683, 8.113), (7.6, 3.613)])
    stroke(2.2, [(13.7, 11.773), (16.317, 8.113), (16.4, 3.613)])
    // Head, bar and fists, each with a cut-out ring that separates it from what is behind.
    dot(12, 7.173, 2.55, clear: true); dot(12, 7.173, 2)
    bar(2.9, clear: true); bar(1.8)
    for x in [7.6, 16.4] as [CGFloat] { dot(x, 3.613, 1.85, clear: true); dot(x, 3.613, 1.3) }
    c.setBlendMode(.normal)
}

func render(background: Bool, color: CGColor) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    func context() -> CGContext {
        CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    }
    // Mark on its own layer, so its cut-outs don't punch through the background.
    let mark = context()
    mark.translateBy(x: 0, y: CGFloat(size)); mark.scaleBy(x: 1, y: -1) // SVG-style: y goes down
    let scale: CGFloat = 27
    mark.translateBy(x: CGFloat(size) / 2 - 12 * scale, y: CGFloat(size) / 2 - 13.6 * scale)
    mark.scaleBy(x: scale, y: scale)
    drawMark(mark, color: color)

    let out = context()
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    if background {
        let gradient = CGGradient(colorsSpace: space, colors: [
            CGColor(srgbRed: 0.18, green: 0.18, blue: 0.19, alpha: 1),
            CGColor(srgbRed: 0.075, green: 0.075, blue: 0.08, alpha: 1)] as CFArray, locations: [0, 1])!
        out.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: .zero, options: []) // light at the top
        // Soft lime glow behind the figure.
        let glow = CGGradient(colorsSpace: space, colors: [lime.copy(alpha: 0.22)!, lime.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
        let center = CGPoint(x: size / 2, y: size / 2)
        out.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: 460, options: [])
    }
    out.draw(mark.makeImage()!, in: rect)
    return out.makeImage()!
}

let dir = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
for (name, image) in [("icon", render(background: true, color: lime)),
                      ("icon-dark", render(background: false, color: lime)),   // iOS draws its own dark backdrop
                      ("icon-tinted", render(background: false, color: white))] { // grayscale, iOS applies the tint
    let dest = CGImageDestinationCreateWithURL(dir.appendingPathComponent("\(name).png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest), "could not write \(name).png")
}
print("wrote icon.png, icon-dark.png, icon-tinted.png to \(dir.path)")
