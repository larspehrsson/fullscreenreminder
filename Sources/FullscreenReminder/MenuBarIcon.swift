import AppKit

enum MenuBarIcon: String, CaseIterable, Identifiable {
    case ribbon = "Ribbon"
    case bell = "Bell"
    case calendar = "Calendar"
    case clock = "Clock"
    case alarm = "Alarm"

    var id: String { rawValue }
}

enum MenuBarIconAppearance: String, CaseIterable, Identifiable {
    case color = "Color"
    case monochrome = "Monochrome"

    var id: String { rawValue }

    var isMonochrome: Bool { self == .monochrome }
}

extension MenuBarIcon {
    private struct CacheKey: Hashable {
        let icon: MenuBarIcon
        let appearance: MenuBarIconAppearance
    }

    private static var cache: [CacheKey: NSImage] = [:]

    func image(appearance: MenuBarIconAppearance) -> NSImage {
        let key = CacheKey(icon: self, appearance: appearance)
        if let cached = Self.cache[key] {
            return cached
        }
        let created = makeImage(appearance: appearance)
        Self.cache[key] = created
        return created
    }

    private func makeImage(appearance: MenuBarIconAppearance) -> NSImage {
        switch (self, appearance) {
        case (.ribbon, .color):
            return Self.makeRibbonColor()
        case (.ribbon, .monochrome):
            return Self.makeRibbonMonochrome()
        case (.bell, .color):
            return Self.makeBellColor()
        case (.bell, .monochrome):
            return Self.makeSymbolTemplate("bell.and.waves.left.and.right.fill", pointSize: 13.5)
        case (.calendar, .color):
            return Self.makeCalendarColor()
        case (.calendar, .monochrome):
            return Self.makeSymbolTemplate("calendar", pointSize: 14.5)
        case (.clock, .color):
            return Self.makeClockColor()
        case (.clock, .monochrome):
            return Self.makeSymbolTemplate("clock", pointSize: 14.5)
        case (.alarm, .color):
            return Self.makeAlarmColor()
        case (.alarm, .monochrome):
            return Self.makeSymbolTemplate("alarm", pointSize: 14.5)
        }
    }

    private static func loadProcessBarImage() -> NSImage? {
        guard let url = Bundle.main.url(forResource: "processbar", withExtension: "png") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }

    private static func makeRibbonColor() -> NSImage {
        guard let src = loadProcessBarImage() else {
            return makeSymbolTemplate("hand.point.up.fill", pointSize: 15)
        }
        let aspect = src.size.width / max(src.size.height, 1)
        let height: CGFloat = 20
        let width = max((height * aspect * 2).rounded() / 2, 14)
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
            let drawW = rect.height * aspect
            let drawRect = NSRect(x: rect.midX - drawW / 2, y: rect.minY, width: drawW, height: rect.height)
            src.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            return true
        }
        image.isTemplate = false
        return image
    }

    /// Converts the colour finger-and-bow PNG into a black-plus-alpha template image: the white
    /// hand fill becomes transparent while both the dark outline and the red ribbon become opaque
    /// template strokes, so macOS tints them automatically for light and dark menu bars.
    private static func makeRibbonMonochrome() -> NSImage {
        guard
            let src = loadProcessBarImage(),
            let tiff = src.tiffRepresentation,
            let srcRep = NSBitmapImageRep(data: tiff)
        else {
            return makeSymbolTemplate("hand.point.up", pointSize: 15)
        }

        let pw = srcRep.pixelsWide
        let ph = srcRep.pixelsHigh
        guard let dstRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pw,
            pixelsHigh: ph,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: pw * 4,
            bitsPerPixel: 32
        ), let dstData = dstRep.bitmapData else {
            return makeSymbolTemplate("hand.point.up", pointSize: 15)
        }

        for y in 0..<ph {
            for x in 0..<pw {
                guard let color = srcRep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                let whiteness = min(color.redComponent, min(color.greenComponent, color.blueComponent))
                let ink = min(max((0.92 - whiteness) / 0.72, 0), 1)
                let outAlpha = UInt8(clamping: Int((color.alphaComponent * ink * 255.0).rounded()))
                let idx = (y * pw + x) * 4
                dstData[idx] = 0
                dstData[idx + 1] = 0
                dstData[idx + 2] = 0
                dstData[idx + 3] = outAlpha
            }
        }

        let monoSource = NSImage(size: NSSize(width: pw, height: ph))
        monoSource.addRepresentation(dstRep)

        let aspect = CGFloat(pw) / CGFloat(max(ph, 1))
        let height: CGFloat = 20
        let width = max((height * aspect * 2).rounded() / 2, 14)
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
            let drawW = rect.height * aspect
            let drawRect = NSRect(x: rect.midX - drawW / 2, y: rect.minY, width: drawW, height: rect.height)
            monoSource.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func makeBellColor() -> NSImage {
        let baseSize = NSSize(width: 19, height: 18)
        let image = NSImage(size: baseSize, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.scaleBy(x: rect.width / baseSize.width, y: rect.height / baseSize.height)
            ctx.translateBy(x: 8.5, y: 8.8)
            ctx.rotate(by: -0.20)
            ctx.translateBy(x: -8.5, y: -8.8)

            let clapper = NSBezierPath(ovalIn: NSRect(x: 7.0, y: 1.6, width: 3.0, height: 2.6))
            NSColor(srgbRed: 0.85, green: 0.43, blue: 0.07, alpha: 1.0).setFill()
            clapper.fill()

            let finial = NSBezierPath(ovalIn: NSRect(x: 7.4, y: 13.8, width: 2.2, height: 2.1))
            NSColor(srgbRed: 0.99, green: 0.70, blue: 0.18, alpha: 1.0).setFill()
            finial.fill()

            let bell = NSBezierPath()
            bell.move(to: NSPoint(x: 8.5, y: 14.6))
            bell.curve(to: NSPoint(x: 4.3, y: 9.2), controlPoint1: NSPoint(x: 5.7, y: 14.4), controlPoint2: NSPoint(x: 4.5, y: 12.1))
            bell.curve(to: NSPoint(x: 2.5, y: 4.5), controlPoint1: NSPoint(x: 4.1, y: 6.8), controlPoint2: NSPoint(x: 3.3, y: 5.4))
            bell.curve(to: NSPoint(x: 3.3, y: 3.5), controlPoint1: NSPoint(x: 2.2, y: 4.0), controlPoint2: NSPoint(x: 2.6, y: 3.5))
            bell.line(to: NSPoint(x: 13.7, y: 3.5))
            bell.curve(to: NSPoint(x: 14.5, y: 4.5), controlPoint1: NSPoint(x: 14.4, y: 3.5), controlPoint2: NSPoint(x: 14.8, y: 4.0))
            bell.curve(to: NSPoint(x: 12.7, y: 9.2), controlPoint1: NSPoint(x: 13.7, y: 5.4), controlPoint2: NSPoint(x: 12.9, y: 6.8))
            bell.curve(to: NSPoint(x: 8.5, y: 14.6), controlPoint1: NSPoint(x: 12.5, y: 12.1), controlPoint2: NSPoint(x: 11.3, y: 14.4))
            bell.close()

            if let grad = NSGradient(colors: [
                NSColor(srgbRed: 1.00, green: 0.80, blue: 0.26, alpha: 1.0),
                NSColor(srgbRed: 0.95, green: 0.50, blue: 0.10, alpha: 1.0)
            ]) {
                grad.draw(in: bell, angle: -90)
            }

            NSColor(srgbRed: 0.68, green: 0.34, blue: 0.04, alpha: 0.48).setStroke()
            bell.lineWidth = 0.65
            bell.stroke()

            for (radius, lineWidth, opacity) in [(5.3, CGFloat(1.25), CGFloat(0.95)), (7.4, CGFloat(1.15), CGFloat(0.75))] {
                let wave = NSBezierPath()
                wave.appendArc(withCenter: NSPoint(x: 9.8, y: 9.8), radius: radius, startAngle: -14, endAngle: 42)
                wave.lineCapStyle = .round
                wave.lineWidth = lineWidth
                NSColor(srgbRed: 0.98, green: 0.58, blue: 0.14, alpha: opacity).setStroke()
                wave.stroke()
            }

            ctx.restoreGState()
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func makeCalendarColor() -> NSImage {
        let baseSize = NSSize(width: 18, height: 18)
        let image = NSImage(size: baseSize, flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.scaleBy(x: rect.width / baseSize.width, y: rect.height / baseSize.height)

            let bodyRect = NSRect(x: 2.0, y: 2.5, width: 14.0, height: 13.5)
            let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 3.0, yRadius: 3.0)

            NSColor(srgbRed: 0.98, green: 0.98, blue: 1.0, alpha: 1.0).setFill()
            bodyPath.fill()

            NSGraphicsContext.current?.saveGraphicsState()
            bodyPath.addClip()
            let headerRect = NSRect(x: bodyRect.minX, y: bodyRect.minY, width: bodyRect.width, height: 4.5)
            NSColor(srgbRed: 0.92, green: 0.24, blue: 0.22, alpha: 1.0).setFill()
            headerRect.fill()
            NSGraphicsContext.current?.restoreGraphicsState()

            NSColor(srgbRed: 0.15, green: 0.18, blue: 0.24, alpha: 0.34).setStroke()
            bodyPath.lineWidth = 0.75
            bodyPath.stroke()

            for rx in [5.5, 12.5] as [CGFloat] {
                let ring = NSBezierPath(roundedRect: NSRect(x: rx - 0.8, y: 1.2, width: 1.6, height: 2.8), xRadius: 0.8, yRadius: 0.8)
                NSColor(srgbRed: 0.35, green: 0.38, blue: 0.44, alpha: 1.0).setFill()
                ring.fill()
            }

            let cols: [CGFloat] = [5.3, 9.0, 12.7]
            let rows: [CGFloat] = [9.6, 13.0]
            for (ri, cy) in rows.enumerated() {
                for (ci, cx) in cols.enumerated() {
                    let dotRect = NSRect(x: cx - 1.15, y: cy - 1.15, width: 2.3, height: 2.3)
                    let dot = NSBezierPath(roundedRect: dotRect, xRadius: 0.6, yRadius: 0.6)
                    if ri == 0 && ci == 1 {
                        NSColor(srgbRed: 0.16, green: 0.50, blue: 0.96, alpha: 1.0).setFill()
                    } else {
                        NSColor(srgbRed: 0.30, green: 0.34, blue: 0.42, alpha: 0.80).setFill()
                    }
                    dot.fill()
                }
            }

            ctx.restoreGState()
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func makeClockColor() -> NSImage {
        let baseSize = NSSize(width: 18, height: 18)
        let image = NSImage(size: baseSize, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.scaleBy(x: rect.width / baseSize.width, y: rect.height / baseSize.height)

            let dial = NSBezierPath(ovalIn: NSRect(x: 2.0, y: 2.0, width: 14.0, height: 14.0))
            NSColor(srgbRed: 0.98, green: 0.99, blue: 1.0, alpha: 1.0).setFill()
            dial.fill()

            NSColor(srgbRed: 0.18, green: 0.46, blue: 0.88, alpha: 1.0).setStroke()
            dial.lineWidth = 1.6
            dial.stroke()

            let hour = NSBezierPath()
            hour.move(to: NSPoint(x: 9.0, y: 9.0))
            hour.line(to: NSPoint(x: 9.0, y: 13.3))
            hour.lineCapStyle = .round
            hour.lineWidth = 1.5
            NSColor(srgbRed: 0.18, green: 0.24, blue: 0.35, alpha: 1.0).setStroke()
            hour.stroke()

            let minute = NSBezierPath()
            minute.move(to: NSPoint(x: 9.0, y: 9.0))
            minute.line(to: NSPoint(x: 12.7, y: 11.4))
            minute.lineCapStyle = .round
            minute.lineWidth = 1.7
            NSColor(srgbRed: 0.96, green: 0.50, blue: 0.12, alpha: 1.0).setStroke()
            minute.stroke()

            let hub = NSBezierPath(ovalIn: NSRect(x: 7.9, y: 7.9, width: 2.2, height: 2.2))
            NSColor(srgbRed: 0.96, green: 0.50, blue: 0.12, alpha: 1.0).setFill()
            hub.fill()

            ctx.restoreGState()
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func makeAlarmColor() -> NSImage {
        let baseSize = NSSize(width: 18, height: 18)
        let image = NSImage(size: baseSize, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.scaleBy(x: rect.width / baseSize.width, y: rect.height / baseSize.height)

            for fx in [4.6, 13.4] as [CGFloat] {
                let foot = NSBezierPath()
                foot.move(to: NSPoint(x: fx, y: 3.4))
                foot.line(to: NSPoint(x: fx < 9 ? fx - 1.1 : fx + 1.1, y: 1.6))
                foot.lineCapStyle = .round
                foot.lineWidth = 1.5
                NSColor(srgbRed: 0.38, green: 0.42, blue: 0.50, alpha: 1.0).setStroke()
                foot.stroke()
            }

            for (cx, angle) in [(4.2, CGFloat(0.62)), (13.8, CGFloat(-0.62))] {
                ctx.saveGState()
                ctx.translateBy(x: cx, y: 13.8)
                ctx.rotate(by: angle)
                let cap = NSBezierPath()
                cap.appendArc(withCenter: .zero, radius: 2.7, startAngle: 0, endAngle: 180)
                cap.close()
                NSColor(srgbRed: 0.92, green: 0.25, blue: 0.24, alpha: 1.0).setFill()
                cap.fill()
                ctx.restoreGState()
            }

            let dial = NSBezierPath(ovalIn: NSRect(x: 3.0, y: 2.4, width: 12.0, height: 12.0))
            NSColor(srgbRed: 0.99, green: 0.99, blue: 1.0, alpha: 1.0).setFill()
            dial.fill()
            NSColor(srgbRed: 0.88, green: 0.22, blue: 0.22, alpha: 1.0).setStroke()
            dial.lineWidth = 1.5
            dial.stroke()

            let hands = NSBezierPath()
            hands.move(to: NSPoint(x: 9.0, y: 11.9))
            hands.line(to: NSPoint(x: 9.0, y: 8.4))
            hands.line(to: NSPoint(x: 11.6, y: 7.0))
            hands.lineCapStyle = .round
            hands.lineJoinStyle = .round
            hands.lineWidth = 1.4
            NSColor(srgbRed: 0.18, green: 0.22, blue: 0.30, alpha: 1.0).setStroke()
            hands.stroke()

            ctx.restoreGState()
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func makeSymbolTemplate(_ symbolName: String, pointSize: CGFloat) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
        let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        let canvasSize = NSSize(width: 18, height: 18)
        let image = NSImage(size: canvasSize, flipped: false) { rect in
            guard let symbol else { return false }
            let symSize = symbol.size
            let scale = min(rect.width / max(symSize.width, 1), rect.height / max(symSize.height, 1))
            let drawW = symSize.width * scale
            let drawH = symSize.height * scale
            let drawRect = NSRect(x: rect.midX - drawW / 2, y: rect.midY - drawH / 2, width: drawW, height: drawH)
            symbol.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            return true
        }
        image.isTemplate = true
        return image
    }
}
