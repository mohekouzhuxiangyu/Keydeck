#!/usr/bin/env swift
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AppKit

let fileManager = FileManager.default
let root = URL(fileURLWithPath: fileManager.currentDirectoryPath)
let buildDir = root.appendingPathComponent(".build")
try fileManager.createDirectory(at: buildDir, withIntermediateDirectories: true)

let canvasSize = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255
    let g = CGFloat((hex >> 8) & 0xFF) / 255
    let b = CGFloat(hex & 0xFF) / 255
    return CGColor(colorSpace: colorSpace, components: [r, g, b, alpha])!
}

func nsColor(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha)
}

guard let ctx = CGContext(
    data: nil,
    width: canvasSize,
    height: canvasSize,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Unable to create bitmap context")
}

ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)

func roundedPath(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func fillGradient(path: CGPath, colors: [CGColor], locations: [CGFloat], start: CGPoint, end: CGPoint) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations) {
        ctx.drawLinearGradient(gradient, start: start, end: end, options: [])
    }
    ctx.restoreGState()
}

func strokeGradient(path: CGPath, colors: [CGColor], locations: [CGFloat], lineWidth: CGFloat, start: CGPoint, end: CGPoint) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setLineWidth(lineWidth)
    ctx.setLineJoin(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations) {
        ctx.drawLinearGradient(gradient, start: start, end: end, options: [])
    }
    ctx.restoreGState()
}

// MARK: - App tile

let tileRect = CGRect(x: 92, y: 92, width: 840, height: 840)
let tileRadius: CGFloat = 190
let tilePath = roundedPath(tileRect, tileRadius)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: color(0x02040A, 0.45))
ctx.addPath(tilePath)
ctx.setFillColor(color(0x0C1426))
ctx.fillPath()
ctx.restoreGState()

fillGradient(
    path: tilePath,
    colors: [color(0x22355F), color(0x121D36), color(0x090F1D)],
    locations: [0, 0.52, 1],
    start: CGPoint(x: 160, y: 900),
    end: CGPoint(x: 880, y: 120)
)

ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()

if let glow = CGGradient(colorsSpace: colorSpace, colors: [color(0x4F8DFF, 0.42), color(0x4F8DFF, 0.0)] as CFArray, locations: [0, 1]) {
    ctx.drawRadialGradient(
        glow,
        startCenter: CGPoint(x: 290, y: 800),
        startRadius: 0,
        endCenter: CGPoint(x: 290, y: 800),
        endRadius: 560,
        options: []
    )
}

if let teal = CGGradient(colorsSpace: colorSpace, colors: [color(0x2DD4BF, 0.20), color(0x2DD4BF, 0.0)] as CFArray, locations: [0, 1]) {
    ctx.drawRadialGradient(
        teal,
        startCenter: CGPoint(x: 840, y: 200),
        startRadius: 0,
        endCenter: CGPoint(x: 840, y: 200),
        endRadius: 420,
        options: []
    )
}

ctx.restoreGState()

strokeGradient(
    path: tilePath,
    colors: [color(0xFFFFFF, 0.32), color(0xFFFFFF, 0.04)],
    locations: [0, 1],
    lineWidth: 3,
    start: CGPoint(x: 160, y: 930),
    end: CGPoint(x: 900, y: 120)
)

// MARK: - Keycaps

func drawGlyph(_ symbol: String, center: CGPoint, fontSize: CGFloat, color glyphColor: NSColor, shadow: Bool) {
    let baseFont = NSFont.systemFont(ofSize: fontSize, weight: .bold)
    let descriptor = baseFont.fontDescriptor.withDesign(.rounded) ?? baseFont.fontDescriptor
    let font = NSFont(descriptor: descriptor, size: fontSize) ?? baseFont
    let attributed = NSAttributedString(
        string: symbol,
        attributes: [.font: font, .foregroundColor: glyphColor]
    )
    let line = CTLineCreateWithAttributedString(attributed)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)

    ctx.saveGState()
    if shadow {
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: color(0x0B1B4D, 0.45))
    }
    ctx.textPosition = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func drawKey(x: CGFloat, y: CGFloat, symbol: String, highlighted: Bool) {
    let width: CGFloat = 268
    let height: CGFloat = 236
    let radius: CGFloat = 52
    let depth: CGFloat = 18

    let baseRect = CGRect(x: x, y: y - depth, width: width, height: height)
    let basePath = roundedPath(baseRect, radius)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 28, color: color(0x01030A, 0.60))
    ctx.addPath(basePath)
    ctx.setFillColor(highlighted ? color(0x2D4EC4) : color(0x7E8CA6))
    ctx.fillPath()
    ctx.restoreGState()

    fillGradient(
        path: basePath,
        colors: highlighted ? [color(0x4C74F0), color(0x223FA8)] : [color(0xB6C2D8), color(0x7F8EA9)],
        locations: [0, 1],
        start: CGPoint(x: x, y: y + height),
        end: CGPoint(x: x, y: y - depth)
    )

    let faceRect = CGRect(x: x, y: y, width: width, height: height)
    let facePath = roundedPath(faceRect, radius)

    fillGradient(
        path: facePath,
        colors: highlighted ? [color(0xA6CBFF), color(0x6EA8FF), color(0x4A76F2)] : [color(0xFFFFFF), color(0xE9EEF6), color(0xCFD8E6)],
        locations: [0, 0.55, 1],
        start: CGPoint(x: x, y: y + height),
        end: CGPoint(x: x, y: y)
    )

    strokeGradient(
        path: facePath,
        colors: highlighted ? [color(0xFFFFFF, 0.75), color(0xFFFFFF, 0.15)] : [color(0xFFFFFF, 0.95), color(0xFFFFFF, 0.25)],
        locations: [0, 1],
        lineWidth: 3,
        start: CGPoint(x: x, y: y + height),
        end: CGPoint(x: x, y: y)
    )

    let glyphColor = highlighted ? nsColor(0xFFFFFF) : nsColor(0x1A2437)
    drawGlyph(symbol, center: CGPoint(x: faceRect.midX, y: faceRect.midY + 2), fontSize: 148, color: glyphColor, shadow: highlighted)
}

let keyWidth: CGFloat = 268
let keyHeight: CGFloat = 236
let gap: CGFloat = 34
let totalWidth = keyWidth * 2 + gap
let totalHeight = keyHeight * 2 + gap
let originX = (CGFloat(canvasSize) - totalWidth) / 2
let originY = (CGFloat(canvasSize) - totalHeight) / 2 + 8

drawKey(x: originX, y: originY, symbol: "⌃", highlighted: false)
drawKey(x: originX + keyWidth + gap, y: originY, symbol: "⇧", highlighted: false)
drawKey(x: originX, y: originY + keyHeight + gap, symbol: "⌘", highlighted: true)
drawKey(x: originX + keyWidth + gap, y: originY + keyHeight + gap, symbol: "⌥", highlighted: false)

// MARK: - Export

guard let image = ctx.makeImage() else { fatalError("Unable to render icon") }
let pngURL = buildDir.appendingPathComponent("AppIcon-1024.png")
guard let destination = CGImageDestinationCreateWithURL(pngURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("Unable to create PNG destination")
}
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { fatalError("Unable to write PNG") }

let iconsetURL = buildDir.appendingPathComponent("AppIcon.iconset")
try? fileManager.removeItem(at: iconsetURL)
try fileManager.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let variants: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, size) in variants {
    let outURL = iconsetURL.appendingPathComponent(name)
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
    process.arguments = ["-z", "\(size)", "\(size)", pngURL.path, "--out", outURL.path]
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { fatalError("sips failed for \(name)") }
}

let icnsURL = buildDir.appendingPathComponent("AppIcon.icns")
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconsetURL.path, "-o", icnsURL.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }

try? fileManager.removeItem(at: iconsetURL)
print("✓ Icon written to \(icnsURL.path)")
