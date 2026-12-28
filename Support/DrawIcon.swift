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
    shade.shadowColor = color(0x17083d, 0.45)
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
        color(0x43219b).setFill()
        background.fill()
    }
    gradient([0x9581ff, 0x6543df, 0x371886], in: background, angle: -68)
    color(0xffffff, 0.24).setStroke()
    background.lineWidth = 5
    background.stroke()

    let handle = NSBezierPath()
    handle.move(to: .init(x: 660, y: 534))
    handle.curve(to: .init(x: 619, y: 370), controlPoint1: .init(x: 862, y: 617),
                 controlPoint2: .init(x: 811, y: 384))
    handle.lineWidth = 49
    color(0xe7e1fb).setStroke()
    shadow(18, dy: -12) { handle.stroke() }
    handle.lineWidth = 34
    color(0xffffff, 0.6).setStroke()
    handle.stroke()

    let bowl = NSBezierPath()
    bowl.move(to: .init(x: 234, y: 590))
    bowl.curve(to: .init(x: 473, y: 268), controlPoint1: .init(x: 234, y: 358),
               controlPoint2: .init(x: 340, y: 268))
    bowl.curve(to: .init(x: 712, y: 590), controlPoint1: .init(x: 606, y: 268),
               controlPoint2: .init(x: 712, y: 358))
    bowl.close()
    shadow(36, dy: -28) {
        color(0xc0b1ec).setFill()
        bowl.fill()
    }
    gradient([0xe2d9ff, 0xffffff, 0xfffafd, 0xd2c5f7, 0x9382c7], in: bowl, angle: -24)
    let rim = NSBezierPath(ovalIn: NSRect(x: 234, y: 509, width: 478, height: 162))
    gradient([0xffffff, 0xfaf6ff], in: rim)
    let inside = NSBezierPath(ovalIn: NSRect(x: 260, y: 532, width: 426, height: 114))
    gradient([0xbbaadd, 0xf2eaff], in: inside)
    NSGraphicsContext.saveGraphicsState()
    inside.addClip()
    gradient([0x8c4522, 0xd38b45, 0xbf7134], in: NSBezierPath(ovalIn: NSRect(x: 249, y: 508, width: 448, height: 118)))
    gradient([0x341711, 0x682b18], in: NSBezierPath(ovalIn: NSRect(x: 272, y: 519, width: 402, height: 92)))
    NSGraphicsContext.restoreGraphicsState()

    for x: CGFloat in [393, 473, 553] {
        let steam = NSBezierPath()
        steam.move(to: .init(x: x, y: 703))
        steam.curve(to: .init(x: x + 8, y: x == 473 ? 824 : 795),
                    controlPoint1: .init(x: x + 44, y: 750),
                    controlPoint2: .init(x: x - 42, y: 750))
        steam.lineWidth = 22
        steam.lineCapStyle = .round
        color(0xffffff, 0.94).setStroke()
        steam.stroke()
    }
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
