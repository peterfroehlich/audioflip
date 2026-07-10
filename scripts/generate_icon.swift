#!/usr/bin/env swift
// Renders the app icon (🔃 on a rounded gradient tile) into an .iconset, then builds AppIcon.icns.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/AppIcon.iconset"

/// Draw two curved arrows forming a clockwise rotation loop, filling an `s`×`s` canvas.
func drawFlipArrows(size s: CGFloat) {
    let cx = s / 2, cy = s / 2
    let r = s * 0.24
    let lineWidth = s * 0.085
    let headLen = s * 0.16
    let headWidth = s * 0.20
    let deg = CGFloat.pi / 180

    NSColor.white.setStroke()
    NSColor.white.setFill()

    // (startDeg, endDeg): each arc sweeps clockwise from start to end, ending in an arrowhead.
    func arc(from startDeg: CGFloat, to endDeg: CGFloat) {
        let path = NSBezierPath()
        path.appendArc(
            withCenter: NSPoint(x: cx, y: cy), radius: r,
            startAngle: startDeg, endAngle: endDeg, clockwise: true)
        path.lineWidth = lineWidth
        path.lineCapStyle = .round
        path.stroke()

        // Arrowhead at the arc's end point, oriented along the clockwise tangent.
        let t = endDeg * deg
        let p = NSPoint(x: cx + r * cos(t), y: cy + r * sin(t))
        let tangent = CGVector(dx: sin(t), dy: -cos(t)) // clockwise direction
        let normal = CGVector(dx: -tangent.dy, dy: tangent.dx)

        let tip = NSPoint(x: p.x + tangent.dx * headLen * 0.6,
                          y: p.y + tangent.dy * headLen * 0.6)
        let baseC = NSPoint(x: p.x - tangent.dx * headLen * 0.4,
                            y: p.y - tangent.dy * headLen * 0.4)
        let left = NSPoint(x: baseC.x + normal.dx * headWidth / 2,
                           y: baseC.y + normal.dy * headWidth / 2)
        let right = NSPoint(x: baseC.x - normal.dx * headWidth / 2,
                            y: baseC.y - normal.dy * headWidth / 2)

        let head = NSBezierPath()
        head.move(to: tip)
        head.line(to: left)
        head.line(to: right)
        head.close()
        head.fill()
    }

    arc(from: 80, to: -70)    // right side, ending low-right, arrow pointing down
    arc(from: 260, to: 110)   // left side, ending high-left, arrow pointing up
}

func makeImage(_ size: Int) -> Data? {
    let s = CGFloat(size)
    let image = NSImage(size: NSSize(width: s, height: s))
    image.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else { image.unlockFocus(); return nil }

    // Rounded tile with vertical gradient (macOS-app-icon look).
    let inset = s * 0.06
    let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.22
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    path.addClip()

    let top = NSColor(calibratedRed: 0.30, green: 0.56, blue: 0.98, alpha: 1)
    let bottom = NSColor(calibratedRed: 0.16, green: 0.34, blue: 0.80, alpha: 1)
    let gradient = NSGradient(starting: top, ending: bottom)
    gradient?.draw(in: rect, angle: -90)

    // Two rotation arrows (a clockwise flip loop), drawn in white.
    drawFlipArrows(size: s)

    ctx.flush()
    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else { return nil }
    return png
}

let fm = FileManager.default
try? fm.removeItem(atPath: outDir)
try! fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

// (base size, is @2x) -> filename
let specs: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png"),
]

for (size, name) in specs {
    guard let data = makeImage(size) else { fatalError("render failed \(name)") }
    try! data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
}
print("wrote iconset: \(outDir)")
