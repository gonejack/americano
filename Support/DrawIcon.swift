import AppKit

// Vector artwork, in 1024-point icon coordinates.
func color(_ rgb: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}

func gradient(_ colors: [Int], in shape: NSBezierPath, angle: CGFloat = -90) {
    NSGradient(colors: colors.map { color($0) })!.draw(in: shape, angle: angle)
}

func shadow(_ blur: CGFloat, dy: CGFloat, fill: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let shade = NSShadow()
    shade.shadowColor = color(0x061033, 0.48)
    shade.shadowOffset = NSSize(width: 0, height: dy)
    shade.shadowBlurRadius = blur
    shade.set()
    fill()
    NSGraphicsContext.restoreGraphicsState()
}

func draw() {
    let background = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                                  xRadius: 186, yRadius: 186)
    shadow(24, dy: -12) {
        color(0x081744).setFill()
        background.fill()
    }
    gradient([0x2e52c7, 0x17309a, 0x0a1957], in: background, angle: -68)
    color(0xffffff, 0.22).setStroke()
    background.lineWidth = 5
    background.stroke()

    // Center the cup and its handle within the icon.
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current?.cgContext.translateBy(x: 15, y: 42)

    let handle = NSBezierPath()
    handle.move(to: .init(x: 660, y: 534))
    handle.curve(to: .init(x: 619, y: 370), controlPoint1: .init(x: 862, y: 617),
                 controlPoint2: .init(x: 811, y: 384))
    let handleShape = NSBezierPath(cgPath: handle.cgPath.copy(
        strokingWithWidth: 49, lineCap: .round, lineJoin: .round, miterLimit: 10, transform: .identity))
    let handleColors = [0xf5f9ff, 0xffffff, 0xd5e2f9, 0x9bb0d7]

    func fillHandle() {
        gradient(handleColors, in: handleShape, angle: -55)
    }

    func drawHandle() {
        fillHandle()
        handle.lineWidth = 18
        handle.lineCapStyle = .round
        handle.lineJoinStyle = .round
        color(0xffffff, 0.28).setStroke()
        handle.stroke()
    }

    shadow(36, dy: -28) { fillHandle() }
    drawHandle()

    let bowl = NSBezierPath()
    bowl.move(to: .init(x: 234, y: 590))
    bowl.curve(to: .init(x: 473, y: 268), controlPoint1: .init(x: 234, y: 358),
               controlPoint2: .init(x: 340, y: 268))
    bowl.curve(to: .init(x: 712, y: 590), controlPoint1: .init(x: 606, y: 268),
               controlPoint2: .init(x: 712, y: 358))
    bowl.close()
    shadow(36, dy: -28) {
        color(0xc2d2f2).setFill()
        bowl.fill()
    }
    gradient([0xe9f0ff, 0xffffff, 0xfbfdff, 0xccdbf7, 0x8398c6], in: bowl, angle: -24)
    let rim = NSBezierPath(ovalIn: NSRect(x: 234, y: 509, width: 478, height: 162))
    gradient([0xffffff, 0xf7faff], in: rim)
    let inside = NSBezierPath(ovalIn: NSRect(x: 260, y: 532, width: 426, height: 114))
    gradient([0xb3c5e8, 0xeef4ff], in: inside)
    NSGraphicsContext.saveGraphicsState()
    inside.addClip()
    gradient([0x8c4522, 0xd38b45, 0xbf7134], in: NSBezierPath(ovalIn: NSRect(x: 249, y: 508, width: 448, height: 118)))
    gradient([0x341711, 0x682b18], in: NSBezierPath(ovalIn: NSRect(x: 272, y: 519, width: 402, height: 92)))
    NSGraphicsContext.restoreGraphicsState()

    // Redraw the visible handle over the bowl's shadow so it joins cleanly.
    func clipOutside(_ shape: NSBezierPath) {
        let clip = NSBezierPath(rect: NSRect(x: 0, y: 0, width: 1024, height: 1024))
        clip.append(shape)
        clip.windingRule = .evenOdd
        clip.addClip()
    }
    NSGraphicsContext.saveGraphicsState()
    clipOutside(bowl)
    clipOutside(rim)
    drawHandle()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let factor = CGFloat(pixels) / 1024
        NSGraphicsContext.current?.cgContext.scaleBy(x: factor, y: factor)
        draw()
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
