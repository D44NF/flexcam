#!/usr/bin/env swift
// Renders the FlexCam icon: a dark stage tile under a warm spotlight with a gold aperture.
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

    // Gold aperture: a disc cut by six blade edges around a hexagonal opening.
    let center = CGPoint(x: 512, y: 488)
    let radius: CGFloat = 250
    let inner: CGFloat = 104
    let hexagon = (0..<6).map { i -> CGPoint in
        let angle = CGFloat(i) * .pi / 3 + .pi / 12
        return CGPoint(x: center.x + inner * cos(angle), y: center.y + inner * sin(angle))
    }

    context.saveGState()
    context.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    context.clip()
    let metal = CGGradient(colorsSpace: space, colors: [gold.top, gold.bottom] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(metal, start: CGPoint(x: center.x, y: center.y + radius),
                               end: CGPoint(x: center.x, y: center.y - radius), options: [])

    context.setStrokeColor(stageBottom)
    context.setLineWidth(15)
    context.setLineCap(.round)
    for i in 0..<6 {
        let start = hexagon[i]
        let next = hexagon[(i + 1) % 6]
        let dx = next.x - start.x, dy = next.y - start.y
        let length = hypot(dx, dy)
        // Extend each hexagon edge past the rim so every blade reaches the edge.
        let end = CGPoint(x: start.x + dx / length * radius * 1.6, y: start.y + dy / length * radius * 1.6)
        context.move(to: start)
        context.addLine(to: end)
    }
    context.strokePath()

    context.addLines(between: hexagon)
    context.closePath()
    context.setFillColor(stageBottom)
    context.fillPath()
    context.restoreGState()

    // Thin rim so the disc reads as a lens on the dark tile.
    context.setStrokeColor(CGColor(srgbRed: 1.0, green: 0.86, blue: 0.55, alpha: 0.55))
    context.setLineWidth(6)
    context.strokeEllipse(in: CGRect(x: center.x - radius - 22, y: center.y - radius - 22,
                                     width: (radius + 22) * 2, height: (radius + 22) * 2))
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
