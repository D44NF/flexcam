#!/usr/bin/env swift
// Renders the FlexCam icon: a dark stage tile under a warm spotlight, with a gold athlete
// hitting a front double biceps inside a laurel wreath.
// Writes Resources/AppIcon.icns and docs/assets/readme/logo.png.
// Usage: swift scripts/render-icon.swift   (run from the repository root)

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let gold = (top: CGColor(srgbRed: 1.0, green: 0.84, blue: 0.50, alpha: 1),
            bottom: CGColor(srgbRed: 0.92, green: 0.56, blue: 0.16, alpha: 1))
let stageTop = CGColor(srgbRed: 0.11, green: 0.10, blue: 0.12, alpha: 1)
let stageBottom = CGColor(srgbRed: 0.035, green: 0.03, blue: 0.04, alpha: 1)
let space = CGColorSpace(name: CGColorSpace.sRGB)!

/// Draws the icon into a square of `size` points, following the macOS icon grid (824 of 1024 is the tile).
func drawIcon(in context: CGContext, size: CGFloat) {
    let scale = size / 1024
    context.scaleBy(x: scale, y: scale)

    // Tile with a soft drop shadow.
    let tileRect = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tile = CGPath(roundedRect: tileRect, cornerWidth: 185, cornerHeight: 185, transform: nil)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 28,
                      color: CGColor(gray: 0, alpha: 0.45))
    context.addPath(tile)
    context.setFillColor(stageBottom)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(tile)
    context.clip()
    let stage = CGGradient(colorsSpace: space, colors: [stageTop, stageBottom] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(stage, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

    // Spotlight from above.
    let spot = CGGradient(colorsSpace: space, colors: [
        CGColor(srgbRed: 1.0, green: 0.78, blue: 0.40, alpha: 0.34),
        CGColor(srgbRed: 1.0, green: 0.78, blue: 0.40, alpha: 0),
    ] as CFArray, locations: [0, 1])!
    context.drawRadialGradient(spot, startCenter: CGPoint(x: 512, y: 980), startRadius: 0,
                               endCenter: CGPoint(x: 512, y: 980), endRadius: 760, options: [])
    context.restoreGState()

    let metal = CGGradient(colorsSpace: space, colors: [gold.top, gold.bottom] as CFArray, locations: [0, 1])!

    // Laurel wreath, a little dimmer than the athlete so the physique stays the hero.
    context.saveGState()
    context.setAlpha(0.8)
    fillGold(laurel(), in: context, gradient: metal, top: 560, bottom: 150)
    context.restoreGState()

    // The athlete: a waist-up front double biceps with a wide V-taper.
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: CGColor(gray: 0, alpha: 0.6))
    fillGold(physique(), in: context, gradient: metal, top: 790, bottom: 270)
    context.restoreGState()

    // Muscle definition, cut into the gold.
    context.setStrokeColor(CGColor(srgbRed: 0.45, green: 0.24, blue: 0.04, alpha: 0.55))
    context.setLineWidth(7)
    context.setLineCap(.round)
    context.addPath(definition())
    context.strokePath()
}

/// Fills the union of `paths` with a vertical gold gradient.
func fillGold(_ paths: [CGPath], in context: CGContext, gradient: CGGradient, top: CGFloat, bottom: CGFloat) {
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    context.setFillColor(CGColor(gray: 1, alpha: 1))
    for path in paths {
        context.addPath(path)
        context.fillPath()
    }
    context.setBlendMode(.sourceIn)
    context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: top), end: CGPoint(x: 512, y: bottom),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    context.endTransparencyLayer()
}

/// The right half of a shape mirrored onto the left, around x = 512.
func mirrored(_ path: CGPath) -> CGPath {
    var flip = CGAffineTransform(translationX: 1024, y: 0).scaledBy(x: -1, y: 1)
    return path.copy(using: &flip)!
}

/// Places the athlete on the tile: drawn at full size around (512, 520), then scaled to fit.
let athlete = CGAffineTransform(translationX: 512, y: 548).scaledBy(x: 0.84, y: 0.84).translatedBy(x: -512, y: -520)

func placed(_ path: CGPath) -> CGPath {
    var transform = athlete
    return path.copy(using: &transform)!
}

func physique() -> [CGPath] {
    let head = CGPath(ellipseIn: CGRect(x: 512 - 48, y: 640, width: 96, height: 116), transform: nil)

    let neck = CGMutablePath()
    neck.addLines(between: [CGPoint(x: 480, y: 668), CGPoint(x: 544, y: 668), CGPoint(x: 556, y: 600), CGPoint(x: 468, y: 600)])
    neck.closeSubpath()

    // Torso, right half: traps, a round deltoid, the lat flare, then the taper into a tight waist.
    let torso = CGMutablePath()
    torso.move(to: CGPoint(x: 512, y: 640))
    torso.addLine(to: CGPoint(x: 546, y: 640))
    torso.addCurve(to: CGPoint(x: 640, y: 600), control1: CGPoint(x: 566, y: 626), control2: CGPoint(x: 604, y: 612))
    torso.addCurve(to: CGPoint(x: 716, y: 560), control1: CGPoint(x: 690, y: 604), control2: CGPoint(x: 716, y: 590))
    torso.addLine(to: CGPoint(x: 690, y: 486))
    torso.addCurve(to: CGPoint(x: 668, y: 420), control1: CGPoint(x: 712, y: 462), control2: CGPoint(x: 700, y: 438))
    torso.addCurve(to: CGPoint(x: 560, y: 304), control1: CGPoint(x: 628, y: 384), control2: CGPoint(x: 568, y: 346))
    torso.addCurve(to: CGPoint(x: 512, y: 292), control1: CGPoint(x: 556, y: 294), control2: CGPoint(x: 540, y: 292))
    torso.closeSubpath()

    // Arm, right half: the biceps peaks up into the crook of the elbow, the forearm rises to the fist,
    // and the triceps hangs under the level upper arm.
    let arm = CGMutablePath()
    arm.move(to: CGPoint(x: 690, y: 600))
    arm.addCurve(to: CGPoint(x: 772, y: 652), control1: CGPoint(x: 712, y: 640), control2: CGPoint(x: 742, y: 656))
    arm.addCurve(to: CGPoint(x: 814, y: 620), control1: CGPoint(x: 798, y: 648), control2: CGPoint(x: 812, y: 640))
    arm.addCurve(to: CGPoint(x: 816, y: 702), control1: CGPoint(x: 814, y: 650), control2: CGPoint(x: 810, y: 680))
    arm.addCurve(to: CGPoint(x: 836, y: 772), control1: CGPoint(x: 806, y: 730), control2: CGPoint(x: 812, y: 768))
    arm.addCurve(to: CGPoint(x: 884, y: 752), control1: CGPoint(x: 860, y: 778), control2: CGPoint(x: 884, y: 772))
    arm.addCurve(to: CGPoint(x: 874, y: 700), control1: CGPoint(x: 886, y: 730), control2: CGPoint(x: 880, y: 712))
    arm.addCurve(to: CGPoint(x: 880, y: 552), control1: CGPoint(x: 898, y: 660), control2: CGPoint(x: 900, y: 590))
    arm.addCurve(to: CGPoint(x: 846, y: 512), control1: CGPoint(x: 872, y: 530), control2: CGPoint(x: 862, y: 514))
    arm.addCurve(to: CGPoint(x: 676, y: 486), control1: CGPoint(x: 800, y: 470), control2: CGPoint(x: 720, y: 470))
    arm.closeSubpath()

    let right = [torso, arm]
    return ([head, neck] + right + right.map(mirrored)).map(placed)
}

/// Pecs, the midline and three rows of abs.
func definition() -> CGPath {
    let half = CGMutablePath()
    half.move(to: CGPoint(x: 512, y: 530))
    half.addQuadCurve(to: CGPoint(x: 660, y: 520), control: CGPoint(x: 596, y: 476))
    for y: CGFloat in [450, 404, 358] {
        half.move(to: CGPoint(x: 528, y: y))
        half.addQuadCurve(to: CGPoint(x: 566, y: y + 4), control: CGPoint(x: 548, y: y - 8))
    }
    half.move(to: CGPoint(x: 716, y: 560))
    half.addQuadCurve(to: CGPoint(x: 700, y: 610), control: CGPoint(x: 716, y: 592))
    let path = CGMutablePath()
    path.addPath(half)
    path.addPath(mirrored(half))
    path.move(to: CGPoint(x: 512, y: 576))
    path.addLine(to: CGPoint(x: 512, y: 316))
    return placed(path)
}

/// Two laurel branches meeting under the athlete and curving up the sides.
func laurel() -> [CGPath] {
    let center = CGPoint(x: 512, y: 486)
    let radius: CGFloat = 322
    let branch = CGMutablePath()
    let start = -84 * CGFloat.pi / 180
    let end = -8 * CGFloat.pi / 180
    branch.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
    let stem = branch.copy(strokingWithWidth: 11, lineCap: .round, lineJoin: .round, miterLimit: 1)

    var leaves: [CGPath] = [stem]
    let count = 9
    for i in 0..<count {
        let angle = start + (end - start) * (CGFloat(i) + 0.5) / CGFloat(count)
        let onArc = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
        let tangent = angle + .pi / 2
        // Leaves alternate outside and inside the stem and tilt toward the tip of the branch.
        let side: CGFloat = i % 2 == 0 ? 1 : -1
        let tilt = tangent - side * 0.6
        let length: CGFloat = 88 - CGFloat(i) * 3
        let leaf = CGMutablePath()
        leaf.move(to: .zero)
        leaf.addQuadCurve(to: CGPoint(x: length, y: 0), control: CGPoint(x: length * 0.5, y: length * 0.38))
        leaf.addQuadCurve(to: .zero, control: CGPoint(x: length * 0.5, y: -length * 0.38))
        leaf.closeSubpath()
        var place = CGAffineTransform(translationX: onArc.x, y: onArc.y).rotated(by: tilt)
        leaves.append(leaf.copy(using: &place)!)
    }
    return leaves + leaves.map(mirrored)
}

func renderPNG(size: Int, to url: URL) throws {
    guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        throw CocoaError(.featureUnsupported)
    }
    context.interpolationQuality = .high
    drawIcon(in: context, size: CGFloat(size))
    guard let image = context.makeImage(),
          let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw CocoaError(.fileWriteUnknown)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("FlexCam-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }

for points in [16, 32, 128, 256, 512] {
    try renderPNG(size: points, to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    try renderPNG(size: points * 2, to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }

try renderPNG(size: 512, to: root.appendingPathComponent("docs/assets/readme/logo.png"))
print("Wrote Resources/AppIcon.icns and docs/assets/readme/logo.png")
