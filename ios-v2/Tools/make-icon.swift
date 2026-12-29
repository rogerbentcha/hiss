// Draws the Hisse mark: a lifter holding a loaded barbell overhead (an original drawing, not an SF Symbol:
// Apple's license forbids symbols in app icons and logos).
// Usage: swift ios-v2/Tools/make-icon.swift ios-v2/Hisse/Assets.xcassets
//   → AppIcon.appiconset/icon{,-dark,-tinted}.png, LaunchMark.imageset/launch-logo@3x.png, Logo.imageset/logo@3x.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let lime = CGColor(srgbRed: 0xC8 / 255, green: 0xF5 / 255, blue: 0x3B / 255, alpha: 1)
let white = CGColor(gray: 1, alpha: 1)
let space = CGColorSpace(name: CGColorSpace.sRGB)!

/// The mark on a 24-unit grid, y going down; gaps are cut out so it works on any background.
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
    func plate(_ x: CGFloat, width: CGFloat, height: CGFloat) {
        c.setBlendMode(.normal)
        c.setFillColor(color)
        let r = CGRect(x: x - width / 2, y: 4.5 - height / 2, width: width, height: height)
        c.addPath(CGPath(roundedRect: r, cornerWidth: width / 2, cornerHeight: width / 2, transform: nil))
        c.fillPath()
    }
    // Legs in a half squat, torso, straight arms up.
    stroke(2.5, [(11.2, 16.4), (8.5, 19.8), (8.9, 23.2)])
    stroke(2.5, [(12.8, 16.4), (15.5, 19.8), (15.1, 23.2)])
    stroke(3.6, [(12, 11.6), (12, 16.4)])
    stroke(2.2, [(10.4, 11.2), (8.4, 4.5)])
    stroke(2.2, [(13.6, 11.2), (15.6, 4.5)])
    // Head, with a cut-out ring that separates it from the torso and arms.
    dot(12, 8.2, 2.6, clear: true); dot(12, 8.2, 2)
    // Barbell: bar and two plates a side, then the fists over it with their own cut-out ring.
    stroke(1.5, [(2.4, 4.5), (21.6, 4.5)])
    for x in [3.6, 20.4] as [CGFloat] { plate(x, width: 1.9, height: 6.6) }
    for x in [5.9, 18.1] as [CGFloat] { plate(x, width: 1.6, height: 4.6) }
    for x in [8.4, 15.6] as [CGFloat] { dot(x, 4.5, 1.85, clear: true); dot(x, 4.5, 1.3) }
    c.setBlendMode(.normal)
}

/// `scale` px per grid unit; the mark spans about 20 × 23 units, centred on (12, 12.9).
func render(size: Int, scale: CGFloat, background: Bool, color: CGColor) -> CGImage {
    func context() -> CGContext {
        CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    }
    // Mark on its own layer, so its cut-outs don't punch through the background.
    let mark = context()
    mark.translateBy(x: 0, y: CGFloat(size)); mark.scaleBy(x: 1, y: -1)
    mark.translateBy(x: CGFloat(size) / 2 - 12 * scale, y: CGFloat(size) / 2 - 12.9 * scale)
    mark.scaleBy(x: scale, y: scale)
    drawMark(mark, color: color)

    let out = context()
    if background {
        let gradient = CGGradient(colorsSpace: space, colors: [
            CGColor(srgbRed: 0.18, green: 0.18, blue: 0.19, alpha: 1),
            CGColor(srgbRed: 0.075, green: 0.075, blue: 0.08, alpha: 1)] as CFArray, locations: [0, 1])!
        out.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: .zero, options: []) // light at the top
        // Soft lime glow behind the figure.
        let glow = CGGradient(colorsSpace: space, colors: [lime.copy(alpha: 0.22)!, lime.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
        let center = CGPoint(x: size / 2, y: size / 2)
        out.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(size) * 0.45, options: [])
    }
    out.draw(mark.makeImage()!, in: CGRect(x: 0, y: 0, width: size, height: size))
    return out.makeImage()!
}

let assets = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let outputs: [(String, CGImage)] = [
    ("AppIcon.appiconset/icon.png", render(size: 1024, scale: 27, background: true, color: lime)),
    ("AppIcon.appiconset/icon-dark.png", render(size: 1024, scale: 27, background: false, color: lime)), // iOS draws its own dark backdrop
    ("AppIcon.appiconset/icon-tinted.png", render(size: 1024, scale: 27, background: false, color: white)), // grayscale, iOS applies the tint
    ("Logo.imageset/logo@3x.png", render(size: 300, scale: 12.5, background: false, color: white)), // template, fills its box
]
for (path, image) in outputs {
    let url = assets.appendingPathComponent(path)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest), "could not write \(path)")
}
// Launch image: the dark icon resized by sips (≈ 120 pt figure). A PNG written straight from here shows
// fine in the app but stays blank on the launch screen.
let sips = Process()
sips.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
sips.arguments = ["-Z", "600", assets.appendingPathComponent("AppIcon.appiconset/icon-dark.png").path,
                  "--out", assets.appendingPathComponent("LaunchMark.imageset/launch-logo@3x.png").path]
sips.standardOutput = FileHandle.nullDevice
try sips.run(); sips.waitUntilExit()
precondition(sips.terminationStatus == 0, "sips failed")
print("wrote \(outputs.map(\.0).joined(separator: ", ")), LaunchMark.imageset/launch-logo@3x.png")
