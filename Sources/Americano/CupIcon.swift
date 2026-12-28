import AppKit
import CoreText

/// A template image picks up the current menu bar tint and selection appearance.
struct CupIcon: Equatable {
    let filled: Bool
    let countdown: String

    func makeImage() -> NSImage {
        let font = countdown == "∞"
            ? NSFont.systemFont(ofSize: 17, weight: .medium)
            : NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: countdown, attributes: [.font: font]))
        let textX: CGFloat = 25
        let width = countdown.isEmpty ? 22 : textX + ceil(CTLineGetTypographicBounds(line, nil, nil, nil))
        let image = NSImage(size: NSSize(width: width, height: 18), flipped: false) { bounds in
            NSColor.black.set()
            let base = bounds.midY - 7
            let rim = bounds.midY + 4
            let handle = NSBezierPath()
            handle.move(to: .init(x: 17, y: rim - 1))
            handle.curve(to: .init(x: 15, y: base + 3),
                         controlPoint1: .init(x: 24.6, y: rim + 1),
                         controlPoint2: .init(x: 21.7, y: base + 3))
            handle.lineWidth = 1.65
            handle.stroke()

            let cup = NSBezierPath()
            cup.move(to: .init(x: 1, y: rim))
            cup.curve(to: .init(x: 9.5, y: base),
                      controlPoint1: .init(x: 1, y: base + 3),
                      controlPoint2: .init(x: 4, y: base))
            cup.curve(to: .init(x: 18, y: rim),
                      controlPoint1: .init(x: 15, y: base),
                      controlPoint2: .init(x: 18, y: base + 3))
            cup.curve(to: .init(x: 1, y: rim),
                      controlPoint1: .init(x: 18, y: rim + 4),
                      controlPoint2: .init(x: 1, y: rim + 4))
            cup.close()
            let opening = NSRect(x: 2.2, y: rim - 2.1, width: 14.6, height: 4.2)
            cup.appendOval(in: opening)
            cup.windingRule = .evenOdd
            cup.fill()

            if filled {
                // A translucent surface leaves a thin visible gap inside the rim.
                let surface = opening.insetBy(dx: 0.65, dy: 0.65).offsetBy(dx: 0, dy: -0.25)
                NSColor.black.withAlphaComponent(0.62).setFill()
                NSBezierPath(ovalIn: surface).fill()
            }
            if !countdown.isEmpty, let context = NSGraphicsContext.current?.cgContext {
                // Center the visible glyphs on the cup, independent of AppKit's title baseline.
                let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
                context.setAllowsFontSubpixelQuantization(false)
                context.textMatrix = .identity
                context.textPosition = CGPoint(x: textX, y: bounds.midY - ink.midY)
                CTLineDraw(line, context)
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
