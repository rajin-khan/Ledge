import AppKit

enum MenuMark {
    static let active: NSImage = {
        let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            let outline = NSBezierPath(
                roundedRect: NSRect(x: 1, y: 2, width: 18, height: 14),
                xRadius: 3.5, yRadius: 3.5)
            outline.lineWidth = 1.5
            outline.stroke()
            for x: CGFloat in [5, 13] {
                NSBezierPath(
                    roundedRect: NSRect(x: x, y: 9, width: 2, height: 3),
                    xRadius: 1, yRadius: 1
                ).fill()
            }
            let smile = NSBezierPath()
            smile.move(to: NSPoint(x: 8.2, y: 7.7))
            smile.curve(
                to: NSPoint(x: 11.8, y: 7.7), controlPoint1: NSPoint(x: 9, y: 5.8),
                controlPoint2: NSPoint(x: 11, y: 5.8))
            smile.lineWidth = 1.4
            smile.lineCapStyle = .round
            smile.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Ledge"
        return image
    }()
    static let paused: NSImage = {
        let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
            NSColor.black.setFill()
            for x: CGFloat in [5, 12] {
                NSBezierPath(
                    roundedRect: NSRect(x: x, y: 3, width: 3, height: 12),
                    xRadius: 1, yRadius: 1
                ).fill()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Ledge paused"
        return image
    }()
}
