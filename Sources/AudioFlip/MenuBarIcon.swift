import AppKit

/// Renders the menu-bar glyph: two curved arrows forming a rotation loop.
/// Template image so it tints to the menu bar color (black on light, white on dark).
///
/// - Normal state: arrows drawn on a transparent background.
/// - Inverted state: a filled tile with the arrows knocked out as transparent negative space.
enum MenuBarIcon {
    static func image(inverted: Bool) -> NSImage {
        let size: CGFloat = 18
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        if inverted {
            drawInverted(size: size)
        } else {
            NSColor.black.setStroke()
            NSColor.black.setFill()
            drawArrows(size: size)
        }
        image.unlockFocus()
        image.isTemplate = true
        return image
    }

    /// Filled rounded tile with the arrow shape erased out of it.
    private static func drawInverted(size s: CGFloat) {
        let inset = s * 0.03
        let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
        let radius = rect.width * 0.28
        NSColor.black.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()

        // Knock out the arrows, leaving transparent negative space.
        NSGraphicsContext.current?.compositingOperation = .destinationOut
        NSColor.black.setStroke()
        NSColor.black.setFill()
        drawArrows(size: s)
        NSGraphicsContext.current?.compositingOperation = .sourceOver
    }

    /// Strokes the two rotation arcs + fills their arrowheads using the current stroke/fill color.
    private static func drawArrows(size s: CGFloat) {
        let cx = s / 2, cy = s / 2
        let r = s * 0.28
        let lineWidth = s * 0.10
        let headLen = s * 0.17
        let headWidth = s * 0.24
        let deg = CGFloat.pi / 180

        func arc(from startDeg: CGFloat, to endDeg: CGFloat) {
            let path = NSBezierPath()
            path.appendArc(
                withCenter: NSPoint(x: cx, y: cy), radius: r,
                startAngle: startDeg, endAngle: endDeg, clockwise: true)
            path.lineWidth = lineWidth
            path.lineCapStyle = .round
            path.stroke()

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

        arc(from: 80, to: -70)   // right side, arrow pointing down
        arc(from: 260, to: 110)  // left side, arrow pointing up
    }
}
