#!/usr/bin/env swift
// Draws the ReadMD app icon (1024x1024 master PNG) following the language of Apple's macOS
// app icons (Notes, Reminders, TextEdit, Music): the plate is the paper, one bold glyph,
// quiet ruled lines, soft depth.   Usage: swift scripts/make-icon.swift out.png
import AppKit

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
let lineCount = CommandLine.arguments.count > 2 ? Int(CommandLine.arguments[2]) ?? 0 : 0

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
let cg = ctx.cgContext

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: a)
}
func shadow(_ dy: CGFloat, _ blur: CGFloat, _ alpha: CGFloat, _ c: NSColor = .black) {
    cg.setShadow(offset: CGSize(width: 0, height: -dy), blur: blur, color: c.withAlphaComponent(alpha).cgColor)
}

// MARK: plate — the whole squircle is the sheet of paper
let plate = NSRect(x: 100, y: 100, width: 824, height: 824)
let platePath = NSBezierPath(roundedRect: plate, xRadius: 186, yRadius: 186)

cg.saveGState(); shadow(14, 26, 0.30); color(0xE8E8EC).setFill(); platePath.fill(); cg.restoreGState()

cg.saveGState()
platePath.addClip()
NSGradient(colors: [color(0xFFFFFF), color(0xF6F6F8), color(0xE9E9ED)],
           atLocations: [0, 0.6, 1], colorSpace: .sRGB)!.draw(in: plate, angle: -90)
cg.restoreGState()

// thin top specular rim and soft outer edge (Tahoe-style glass edge)
cg.saveGState()
platePath.addClip()
let rim = NSBezierPath(roundedRect: plate.insetBy(dx: 2, dy: 2), xRadius: 184, yRadius: 184)
rim.lineWidth = 4; color(0xFFFFFF, 0.95).setStroke(); rim.stroke()
let edge = NSBezierPath(roundedRect: plate.insetBy(dx: 0.75, dy: 0.75), xRadius: 185, yRadius: 185)
edge.lineWidth = 1.5; color(0x6E6E78, 0.30).setStroke(); edge.stroke()
cg.restoreGState()

// MARK: ruled lines (quiet, like Notes / Reminders)
func rule(_ y: CGFloat, _ x0: CGFloat, _ x1: CGFloat) {
    let p = NSBezierPath()
    p.move(to: NSPoint(x: x0, y: y)); p.line(to: NSPoint(x: x1, y: y))
    p.lineWidth = 9; p.lineCapStyle = .round
    color(0xCFD0D6).setStroke(); p.stroke()
}
if lineCount >= 1 { rule(300, 262, 762) }
if lineCount >= 2 { rule(226, 262, 590) }

// MARK: the glyph — a bold "#", the Markdown heading mark, in system blue
let cx: CGFloat = 512, cy: CGFloat = lineCount == 0 ? 512 : 596          // centre of the glyph
let half: CGFloat = 196                           // half height of stems
let stem: CGFloat = 96                            // half distance between stems
let bar: CGFloat = 76                             // half distance between bars
let reach: CGFloat = 228                          // half width of bars

func hashPath() -> NSBezierPath {
    let p = NSBezierPath()
    p.move(to: NSPoint(x: cx - stem, y: cy - half)); p.line(to: NSPoint(x: cx - stem, y: cy + half))
    p.move(to: NSPoint(x: cx + stem, y: cy - half)); p.line(to: NSPoint(x: cx + stem, y: cy + half))
    p.move(to: NSPoint(x: cx - reach, y: cy + bar)); p.line(to: NSPoint(x: cx + reach, y: cy + bar))
    p.move(to: NSPoint(x: cx - reach, y: cy - bar)); p.line(to: NSPoint(x: cx + reach, y: cy - bar))
    p.lineWidth = 66; p.lineCapStyle = .round; p.lineJoinStyle = .round
    return p
}

// shadow pass
cg.saveGState(); shadow(9, 16, 0.18, color(0x0A3C99)); color(0x1A6DFF).setStroke(); hashPath().stroke(); cg.restoreGState()

// gradient fill clipped to the stroke
cg.saveGState()
cg.saveGState()
let strokeOutline = hashPath().cgPath.copy(strokingWithWidth: 66, lineCap: .round, lineJoin: .round, miterLimit: 10)
cg.addPath(strokeOutline); cg.clip()
NSGradient(colors: [color(0x4DA8FF), color(0x0A7AFF), color(0x0A6AF0)],
           atLocations: [0, 0.55, 1], colorSpace: .sRGB)!
    .draw(in: NSRect(x: cx - 240, y: cy - 240, width: 480, height: 480), angle: -90)
// soft specular on the upper part of the strokes
NSGradient(colors: [NSColor.white.withAlphaComponent(0.18), NSColor.white.withAlphaComponent(0)],
           atLocations: [0, 1], colorSpace: .sRGB)!
    .draw(in: NSRect(x: cx - 240, y: cy, width: 480, height: 240), angle: -90)
cg.restoreGState()
cg.restoreGState()

NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
