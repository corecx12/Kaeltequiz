import SwiftUI

/// Farben und Design einer Kleidungs-Ausführung je Stufe.
struct OutfitStyle {
    enum Trim { case stripes, plain, reflectors, gold }

    let main: Color
    let dark: Color
    let accent: Color
    let trim: Trim
    let vest: Color
    let vestBand: Color
    let helmet: Color
    let leather: Color

    static func forStage(_ stage: Int) -> OutfitStyle {
        switch stage {
        case 0: // Azubi: grün mit Streifen
            return OutfitStyle(main: Color(red: 0.22, green: 0.58, blue: 0.32),
                               dark: Color(red: 0.13, green: 0.40, blue: 0.22),
                               accent: Color(white: 0.96), trim: .stripes,
                               vest: Color(red: 0.72, green: 0.93, blue: 0.18),
                               vestBand: Color(white: 0.85),
                               helmet: Color(red: 0.25, green: 0.66, blue: 0.36),
                               leather: Color(red: 0.49, green: 0.29, blue: 0.12))
        case 1: // Junggeselle: grau und hellblau, schlicht
            return OutfitStyle(main: Color(red: 0.56, green: 0.59, blue: 0.63),
                               dark: Color(red: 0.38, green: 0.41, blue: 0.45),
                               accent: Color(red: 0.55, green: 0.78, blue: 0.97), trim: .plain,
                               vest: Color(red: 1.0, green: 0.55, blue: 0.10),
                               vestBand: Color(white: 0.85),
                               helmet: Color(red: 0.55, green: 0.78, blue: 0.97),
                               leather: Color(red: 0.40, green: 0.33, blue: 0.28))
        case 2: // Monteur: dunkelblau mit Reflektoren
            return OutfitStyle(main: Color(red: 0.12, green: 0.20, blue: 0.40),
                               dark: Color(red: 0.07, green: 0.12, blue: 0.27),
                               accent: Color(red: 0.86, green: 0.89, blue: 0.92), trim: .reflectors,
                               vest: Color(red: 0.98, green: 0.88, blue: 0.15),
                               vestBand: Color(red: 0.86, green: 0.89, blue: 0.92),
                               helmet: Color(red: 0.12, green: 0.25, blue: 0.55),
                               leather: Color(red: 0.15, green: 0.15, blue: 0.17))
        default: // Obermonteur: schwarz und gold, edel
            return OutfitStyle(main: Color(red: 0.13, green: 0.13, blue: 0.15),
                               dark: Color(red: 0.06, green: 0.06, blue: 0.07),
                               accent: Color(red: 0.86, green: 0.69, blue: 0.26), trim: .gold,
                               vest: Color(red: 0.16, green: 0.16, blue: 0.18),
                               vestBand: Color(red: 0.86, green: 0.69, blue: 0.26),
                               helmet: Color(white: 0.96),
                               leather: Color(red: 0.30, green: 0.18, blue: 0.08))
        }
    }
}

/// Das Männchen bei Würth. Startet in Unterhose, gekaufte Kleidung wird
/// in der Ausführung ihrer Stufe darübergezeichnet. Raster 200 × 380.
/// Beim Tanzen schwingen Arme und Beine; die Zeichenfläche reicht dafür
/// über den Rahmen hinaus, damit erhobene Arme nicht abgeschnitten werden.
struct FigureView: View {
    var worn: [String]
    /// SF-Symbol des Werkzeugs in der rechten Hand.
    var heldTool: String? = nil
    /// Sekunden seit Tanzbeginn, nil = steht still.
    var danceTime: Double? = nil
    /// Stärke der Tanzbewegung (0–1), für sanftes Ein- und Ausblenden.
    var danceAmount: Double = 1

    static let dancePeriod = 0.8

    private static let skin = Color(red: 0.96, green: 0.80, blue: 0.67)
    private static let skinShade = Color(red: 0.89, green: 0.70, blue: 0.57)
    private static let hair = Color(red: 0.92, green: 0.77, blue: 0.38)
    private static let ink = Color(red: 0.15, green: 0.17, blue: 0.21)
    private static let toolColor = Color(red: 0.85, green: 0.12, blue: 0.12)

    /// Zusätzlicher Zeichenrand im Raster (links/rechts bzw. oben/unten).
    private static let marginX: CGFloat = 110
    private static let marginY: CGFloat = 40

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / 200, geo.size.height / 380)
            Canvas { ctx, size in
                ctx.translateBy(x: size.width / 2 - 100 * scale, y: size.height / 2 - 190 * scale)
                ctx.scaleBy(x: scale, y: scale)
                draw(&ctx)
            }
            .frame(width: geo.size.width + 2 * Self.marginX * scale,
                   height: geo.size.height + 2 * Self.marginY * scale)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
            .allowsHitTesting(false)
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var items: [ClothingItem] { worn.compactMap { Catalog.clothing($0) } }

    private var accessibilityText: String {
        let names = items.map { "\($0.name) (\(Stages.all[$0.stage].title))" }
        return names.isEmpty ? "Männchen in Unterhose" : "Männchen mit " + names.joined(separator: ", ")
    }

    /// Ausführung des getragenen Teils einer Art, falls getragen.
    private func style(_ kind: String) -> OutfitStyle? {
        items.first { $0.kind == kind }.map { OutfitStyle.forStage($0.stage) }
    }

    private func rr(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous)
    }

    private func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
    }

    private func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: x1, y: y1))
        p.addLine(to: CGPoint(x: x2, y: y2))
        return p
    }

    private func dome(from left: CGFloat, to right: CGFloat, base: CGFloat, top: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: left, y: base))
        p.addQuadCurve(to: CGPoint(x: right, y: base), control: CGPoint(x: (left + right) / 2, y: top))
        p.closeSubpath()
        return p
    }

    // MARK: Tanzen

    private struct Pose {
        var leftArm = 0.0, rightArm = 0.0, leftLeg = 0.0, rightLeg = 0.0
        var bounce = 0.0, tilt = 0.0
    }

    private var pose: Pose {
        guard let t = danceTime else { return Pose() }
        let a = max(0, min(1, danceAmount))
        let phi = 2 * Double.pi * t / Self.dancePeriod
        let s = sin(phi)
        return Pose(leftArm: a * (1.2 + 1.0 * s),
                    rightArm: -a * (1.2 - 1.0 * s),
                    leftLeg: a * 0.22 * max(0, s),
                    rightLeg: -a * 0.22 * max(0, -s),
                    bounce: -a * 7 * abs(s),
                    tilt: a * 0.06 * s)
    }

    /// Dreht den Kontext um einen Punkt.
    private func rotated(_ ctx: GraphicsContext, around p: CGPoint, by angle: Double) -> GraphicsContext {
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        c.rotate(by: .radians(angle))
        c.translateBy(x: -p.x, y: -p.y)
        return c
    }

    /// Zeichnet das Männchen in Teilen: Beine, Rumpf mit Kopf und Arme
    /// werden jeweils ausgeschnitten und um Hüfte bzw. Schulter gedreht.
    private func draw(_ ctx: inout GraphicsContext) {
        let p = pose
        var base = ctx
        base.translateBy(x: 0, y: p.bounce)
        base = rotated(base, around: CGPoint(x: 100, y: 366), by: p.tilt)

        // Beine zuerst, der Rumpf überdeckt die Hüfte.
        for (clip, pivot, angle) in [
            (CGRect(x: -100, y: 226, width: 200, height: 260), CGPoint(x: 80, y: 234), p.leftLeg),
            (CGRect(x: 100, y: 226, width: 200, height: 260), CGPoint(x: 120, y: 234), p.rightLeg)
        ] {
            var c = rotated(base, around: pivot, by: angle)
            c.clip(to: Path(clip))
            drawAll(&c)
        }

        var torso = Path(CGRect(x: 61, y: 96, width: 78, height: 144))
        torso.addRect(CGRect(x: -100, y: -100, width: 400, height: 196))
        var t = base
        t.clip(to: torso)
        drawAll(&t)

        // Linker Arm
        var left = rotated(base, around: CGPoint(x: 49, y: 112), by: p.leftArm)
        left.clip(to: Path(CGRect(x: -100, y: 96, width: 161, height: 144)))
        drawAll(&left)

        // Rechter Arm mit Werkzeug; die Hand liegt über dem Griff.
        var right = rotated(base, around: CGPoint(x: 151, y: 112), by: p.rightArm)
        if let symbol = heldTool {
            var image = right.resolve(Image(systemName: symbol))
            image.shading = .color(Self.toolColor)
            let box = CGRect(x: 135, y: 208, width: 34, height: 34)
            let fit = image.size.width > 0 && image.size.height > 0
                ? min(box.width / image.size.width, box.height / image.size.height) : 1
            let w = image.size.width * fit, h = image.size.height * fit
            right.draw(image, in: CGRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h))
        }
        right.clip(to: Path(CGRect(x: 139, y: 96, width: 161, height: 144)))
        drawAll(&right)
    }

    private func drawAll(_ ctx: inout GraphicsContext) {
        drawBody(&ctx)
        drawShirt(&ctx)
        drawPants(&ctx)
        drawJacket(&ctx)
        drawVest(&ctx)
        drawBelt(&ctx)
        drawHands(&ctx)
        drawShoes(&ctx)
        drawHead(&ctx)
    }

    // MARK: Körper

    private func drawBody(_ ctx: inout GraphicsContext) {
        let skin = Self.skin
        ctx.fill(rr(66, 232, 28, 122, 12), with: .color(skin))
        ctx.fill(rr(106, 232, 28, 122, 12), with: .color(skin))
        ctx.fill(rr(38, 104, 22, 100, 11), with: .color(skin))
        ctx.fill(rr(140, 104, 22, 100, 11), with: .color(skin))
        ctx.fill(rr(62, 98, 76, 108, 20), with: .color(skin))
        ctx.fill(rr(91, 84, 18, 20, 4), with: .color(Self.skinShade))
        ctx.fill(ellipse(62, 350, 36, 14), with: .color(skin))
        ctx.fill(ellipse(102, 350, 36, 14), with: .color(skin))

        // Unterhose (Boxershorts)
        ctx.fill(rr(62, 192, 76, 48, 8), with: .color(Color(red: 0.55, green: 0.77, blue: 1.0)))
        ctx.stroke(line(100, 200, 100, 230), with: .color(.white.opacity(0.7)), lineWidth: 2)

        // Kopf
        ctx.fill(ellipse(62, 50, 10, 18), with: .color(Self.skinShade))
        ctx.fill(ellipse(128, 50, 10, 18), with: .color(Self.skinShade))
        ctx.fill(ellipse(68, 26, 64, 66), with: .color(skin))
        ctx.fill(ellipse(87, 55, 7, 7), with: .color(Self.ink))
        ctx.fill(ellipse(106, 55, 7, 7), with: .color(Self.ink))
        var mouth = Path()
        mouth.move(to: CGPoint(x: 91, y: 73))
        mouth.addQuadCurve(to: CGPoint(x: 109, y: 73), control: CGPoint(x: 100, y: 81))
        ctx.stroke(mouth, with: .color(Self.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        // Blonder Boxerschnitt: kurz, oben etwas voller
        var hair = Path()
        hair.move(to: CGPoint(x: 68, y: 52))
        hair.addQuadCurve(to: CGPoint(x: 132, y: 52), control: CGPoint(x: 100, y: 4))
        hair.addQuadCurve(to: CGPoint(x: 68, y: 52), control: CGPoint(x: 100, y: 34))
        ctx.fill(hair, with: .color(Self.hair))
    }

    // MARK: Oberteil

    private func drawShirt(_ ctx: inout GraphicsContext) {
        let polo = style("polo")
        guard let s = polo ?? style("tshirt") else { return }
        ctx.fill(rr(36, 102, 26, 42, 10), with: .color(s.main))
        ctx.fill(rr(138, 102, 26, 42, 10), with: .color(s.main))
        ctx.fill(rr(60, 98, 80, 102, 18), with: .color(s.main))
        ctx.fill(ellipse(88, 94, 24, 12), with: .color(Self.skinShade))

        switch s.trim {
        case .stripes:
            ctx.fill(rr(60, 138, 80, 6), with: .color(s.accent))
            ctx.fill(rr(36, 130, 26, 4), with: .color(s.accent))
            ctx.fill(rr(138, 130, 26, 4), with: .color(s.accent))
        case .plain:
            ctx.fill(rr(36, 136, 26, 6, 2), with: .color(s.accent))
            ctx.fill(rr(138, 136, 26, 6, 2), with: .color(s.accent))
        case .reflectors:
            ctx.fill(rr(60, 150, 80, 5), with: .color(s.accent))
        case .gold:
            ctx.stroke(ellipse(88, 94, 24, 12), with: .color(s.accent), lineWidth: 2)
        }

        if polo != nil {
            var left = Path()
            left.move(to: CGPoint(x: 84, y: 96))
            left.addLine(to: CGPoint(x: 99, y: 112))
            left.addLine(to: CGPoint(x: 97, y: 95))
            left.closeSubpath()
            var right = Path()
            right.move(to: CGPoint(x: 116, y: 96))
            right.addLine(to: CGPoint(x: 101, y: 112))
            right.addLine(to: CGPoint(x: 103, y: 95))
            right.closeSubpath()
            ctx.fill(left, with: .color(s.dark))
            ctx.fill(right, with: .color(s.dark))
            ctx.fill(rr(98, 108, 4, 20, 1), with: .color(s.dark))
            for y in [114, 122] as [CGFloat] {
                ctx.fill(ellipse(98.5, y, 3, 3), with: .color(s.trim == .gold ? s.accent : .white))
            }
        }
    }

    // MARK: Hose

    private func drawPants(_ ctx: inout GraphicsContext) {
        guard let s = style("latzhose") else { return }
        let c = s.trim == .plain ? s.main : s.dark
        ctx.fill(rr(62, 186, 76, 54, 8), with: .color(c))
        ctx.fill(rr(64, 230, 32, 122, 8), with: .color(c))
        ctx.fill(rr(104, 230, 32, 122, 8), with: .color(c))
        ctx.fill(rr(74, 128, 52, 64, 6), with: .color(c))
        ctx.fill(rr(76, 100, 8, 32, 3), with: .color(c))
        ctx.fill(rr(116, 100, 8, 32, 3), with: .color(c))
        ctx.fill(rr(88, 142, 24, 16, 3), with: .color(.white.opacity(0.15)))

        switch s.trim {
        case .stripes:
            ctx.fill(rr(64, 236, 4, 112), with: .color(s.accent))
            ctx.fill(rr(132, 236, 4, 112), with: .color(s.accent))
        case .plain:
            ctx.fill(rr(68, 296, 24, 22, 5), with: .color(s.accent.opacity(0.6)))
            ctx.fill(rr(108, 296, 24, 22, 5), with: .color(s.accent.opacity(0.6)))
        case .reflectors:
            for y in [316, 330] as [CGFloat] {
                ctx.fill(rr(64, y, 32, 5), with: .color(s.accent))
                ctx.fill(rr(104, y, 32, 5), with: .color(s.accent))
            }
        case .gold:
            ctx.fill(ellipse(77, 126, 6, 6), with: .color(s.accent))
            ctx.fill(ellipse(117, 126, 6, 6), with: .color(s.accent))
            ctx.fill(rr(88, 142, 24, 2), with: .color(s.accent))
        }
    }

    // MARK: Jacken

    private func drawJacket(_ ctx: inout GraphicsContext) {
        if let s = style("kaelteschutzjacke") {
            ctx.fill(rr(30, 100, 32, 106, 14), with: .color(s.main))
            ctx.fill(rr(138, 100, 32, 106, 14), with: .color(s.main))
            ctx.fill(rr(56, 94, 88, 120, 20), with: .color(s.main))
            for y in stride(from: 118, through: 196, by: 18) {
                let yy = CGFloat(y)
                ctx.stroke(line(58, yy, 142, yy), with: .color(s.dark), lineWidth: 2)
                ctx.stroke(line(32, yy, 60, yy), with: .color(s.dark), lineWidth: 2)
                ctx.stroke(line(140, yy, 168, yy), with: .color(s.dark), lineWidth: 2)
            }
            ctx.stroke(line(100, 100, 100, 212), with: .color(s.dark), lineWidth: 2.5)
            ctx.fill(ellipse(78, 86, 44, 20), with: .color(Color(red: 0.94, green: 0.91, blue: 0.85)))
            trimBand(&ctx, s, y: 168, left: 30, width: 140)
        } else if let s = style("softshelljacke") {
            ctx.fill(rr(36, 102, 26, 102, 12), with: .color(s.main))
            ctx.fill(rr(138, 102, 26, 102, 12), with: .color(s.main))
            ctx.fill(rr(60, 96, 80, 114, 16), with: .color(s.main))
            ctx.fill(rr(60, 96, 80, 22, 14), with: .color(s.dark))
            ctx.fill(rr(84, 88, 32, 14, 6), with: .color(s.dark))
            ctx.stroke(line(100, 100, 100, 208),
                       with: .color(s.trim == .gold ? s.accent : Color(white: 0.8)), lineWidth: 2)
            switch s.trim {
            case .stripes:
                ctx.fill(rr(36, 150, 26, 4), with: .color(s.accent))
                ctx.fill(rr(138, 150, 26, 4), with: .color(s.accent))
            case .plain:
                ctx.fill(rr(64, 126, 24, 4, 2), with: .color(s.accent))
            case .reflectors:
                ctx.fill(rr(36, 160, 26, 4), with: .color(s.accent))
                ctx.fill(rr(138, 160, 26, 4), with: .color(s.accent))
                ctx.fill(rr(60, 170, 80, 4), with: .color(s.accent))
            case .gold:
                ctx.fill(rr(84, 100, 32, 2), with: .color(s.accent))
            }
        } else if let s = style("arbeitsjacke") {
            ctx.fill(rr(34, 102, 28, 102, 12), with: .color(s.main))
            ctx.fill(rr(138, 102, 28, 102, 12), with: .color(s.main))
            ctx.fill(rr(58, 98, 40, 112, 14), with: .color(s.main))
            ctx.fill(rr(102, 98, 40, 112, 14), with: .color(s.main))
            ctx.fill(rr(66, 128, 22, 16, 3), with: .color(s.dark))
            ctx.fill(rr(112, 128, 22, 16, 3), with: .color(s.dark))
            trimBand(&ctx, s, y: 168, left: 34, width: 132)
        }
    }

    /// Querstreifen auf Jacken je nach Ausführung.
    private func trimBand(_ ctx: inout GraphicsContext, _ s: OutfitStyle, y: CGFloat, left: CGFloat, width: CGFloat) {
        switch s.trim {
        case .stripes:
            ctx.fill(rr(left, y, width, 6), with: .color(s.accent))
        case .plain:
            ctx.fill(rr(left, y, width, 4), with: .color(s.accent))
        case .reflectors:
            ctx.fill(rr(left, y - 8, width, 5), with: .color(s.accent))
            ctx.fill(rr(left, y + 4, width, 5), with: .color(s.accent))
        case .gold:
            ctx.fill(rr(left, y, width, 3), with: .color(s.accent))
        }
    }

    // MARK: Weste, Gürtel

    private func drawVest(_ ctx: inout GraphicsContext) {
        guard let s = style("warnweste") else { return }
        ctx.fill(rr(62, 104, 34, 92, 8), with: .color(s.vest))
        ctx.fill(rr(104, 104, 34, 92, 8), with: .color(s.vest))
        ctx.fill(rr(70, 98, 14, 12, 3), with: .color(s.vest))
        ctx.fill(rr(116, 98, 14, 12, 3), with: .color(s.vest))
        for y in [150, 172] as [CGFloat] {
            ctx.fill(rr(62, y, 34, 6), with: .color(s.vestBand))
            ctx.fill(rr(104, y, 34, 6), with: .color(s.vestBand))
        }
        if s.trim == .stripes {
            ctx.fill(rr(62, 104, 3, 92), with: .color(s.main))
            ctx.fill(rr(135, 104, 3, 92), with: .color(s.main))
        }
    }

    private func drawBelt(_ ctx: inout GraphicsContext) {
        guard let s = style("werkzeugguertel") else { return }
        let buckle = s.trim == .gold ? s.accent : Color(white: 0.75)
        // Gürtel und Taschen bleiben am Rumpf (x 61–139), damit sie beim
        // Tanzen nicht mit den Armen mitschwingen.
        ctx.fill(rr(61, 190, 78, 10, 3), with: .color(s.leather))
        ctx.fill(rr(94, 188, 12, 14, 2), with: .color(buckle))
        ctx.fill(rr(116, 196, 23, 30, 5), with: .color(s.leather))
        ctx.fill(rr(61, 196, 20, 24, 5), with: .color(s.leather))
        ctx.fill(rr(122, 184, 4, 14, 1), with: .color(Color(red: 0.86, green: 0.15, blue: 0.15)))
        ctx.fill(rr(130, 186, 4, 12, 1), with: .color(Color(white: 0.6)))
        if s.trim == .stripes || s.trim == .reflectors {
            ctx.fill(rr(116, 206, 23, 3), with: .color(s.accent))
        }
    }

    // MARK: Hände, Schuhe

    private func drawHands(_ ctx: inout GraphicsContext) {
        let gloves = style("handschuhe")
        for x in [39, 139] as [CGFloat] {
            if let s = gloves {
                let c = s.trim == .plain ? s.accent : s.main
                ctx.fill(rr(x - 1, 192, 24, 10, 3), with: .color(s.dark))
                ctx.fill(ellipse(x, 198, 22, 24), with: .color(c))
                if s.trim != .plain {
                    ctx.fill(rr(x - 1, 196, 24, 3), with: .color(s.accent))
                }
            } else {
                ctx.fill(ellipse(x, 198, 22, 22), with: .color(Self.skin))
            }
        }
    }

    private func drawShoes(_ ctx: inout GraphicsContext) {
        guard let s = style("sicherheitsschuhe") else { return }
        let sole = s.trim == .gold ? s.accent : Color(white: 0.55)
        for x in [58, 100] as [CGFloat] {
            ctx.fill(rr(x, 342, 42, 24, 9), with: .color(s.trim == .plain ? s.dark : s.main))
            ctx.fill(rr(x, 360, 42, 6, 3), with: .color(sole))
            ctx.fill(rr(x + 26, 346, 12, 10, 4), with: .color(s.trim == .plain ? s.accent : s.dark))
            if s.trim == .stripes || s.trim == .reflectors {
                ctx.fill(rr(x + 4, 350, 18, 3), with: .color(s.accent))
            }
        }
    }

    // MARK: Kopf

    private func drawHead(_ ctx: inout GraphicsContext) {
        if let s = style("schutzbrille") {
            ctx.stroke(line(66, 57, 134, 57), with: .color(s.dark), lineWidth: 3)
            let lens = rr(80, 49, 40, 15, 6)
            ctx.fill(lens, with: .color(Color(red: 0.55, green: 0.85, blue: 0.95).opacity(0.55)))
            ctx.stroke(lens, with: .color(s.trim == .gold ? s.accent : s.dark), lineWidth: 2)
        }

        let muffs = style("gehoerschutz")
        if let s = muffs {
            var arc = Path()
            arc.move(to: CGPoint(x: 64, y: 54))
            arc.addQuadCurve(to: CGPoint(x: 136, y: 54), control: CGPoint(x: 100, y: -8))
            ctx.stroke(arc, with: .color(s.dark), lineWidth: 6)
        }

        let helmet = style("helm")
        let cap = helmet == nil ? style("cap") : nil
        if let s = helmet {
            ctx.fill(dome(from: 62, to: 138, base: 50, top: -10), with: .color(s.helmet))
            ctx.fill(rr(54, 44, 92, 9, 4), with: .color(s.helmet))
            let ridge: Color = s.trim == .gold ? s.accent : .white.opacity(0.35)
            ctx.fill(rr(97, 10, 6, 36, 3), with: .color(ridge))
            if s.trim == .reflectors {
                ctx.fill(rr(68, 34, 64, 4), with: .color(s.accent))
            }
        } else if let s = cap {
            ctx.fill(dome(from: 66, to: 134, base: 46, top: 2), with: .color(s.main))
            ctx.fill(rr(100, 40, 48, 8, 4), with: .color(s.dark))
            switch s.trim {
            case .stripes: ctx.fill(rr(70, 34, 60, 4), with: .color(s.accent))
            case .plain: ctx.fill(ellipse(96, 10, 8, 6), with: .color(s.accent))
            case .reflectors: ctx.fill(rr(100, 40, 48, 3), with: .color(s.accent))
            case .gold: ctx.fill(ellipse(92, 22, 16, 10), with: .color(s.accent))
            }
        }

        if let s = style("stirnlampe") {
            let y: CGFloat = helmet != nil ? 24 : (cap != nil ? 28 : 38)
            if helmet == nil && cap == nil {
                ctx.stroke(line(68, y + 5, 132, y + 5), with: .color(s.dark), lineWidth: 4)
            }
            ctx.fill(ellipse(88, y - 6, 24, 22), with: .color(Color(red: 1.0, green: 0.95, blue: 0.6).opacity(0.35)))
            ctx.fill(rr(91, y, 18, 11, 3), with: .color(s.trim == .gold ? s.accent : s.dark))
            ctx.fill(ellipse(96, y + 2, 8, 7), with: .color(Color(red: 1.0, green: 0.93, blue: 0.45)))
        }

        if let s = muffs {
            ctx.fill(rr(55, 44, 16, 28, 7), with: .color(s.main))
            ctx.fill(rr(129, 44, 16, 28, 7), with: .color(s.main))
            if s.trim != .plain {
                ctx.fill(rr(55, 56, 16, 3), with: .color(s.accent))
                ctx.fill(rr(129, 56, 16, 3), with: .color(s.accent))
            }
        }
    }
}

/// Männchen mit Tanz: Antippen lässt es ein paar Sekunden tanzen, der
/// Schalter „Tanzen“ (gespeichert in `figureDancing`) lässt es dauerhaft tanzen.
/// In der rechten Hand hält es das wertvollste Werkzeug aus dem Eimer.
struct DancingFigure: View {
    @EnvironmentObject private var store: GameStore
    @AppStorage("figureDancing") private var alwaysDance = false
    @State private var start: Date?
    @State private var end: Date?

    static let tapDuration: TimeInterval = 3
    static let fade: TimeInterval = 0.25

    private var heldTool: String? {
        Catalog.tools.last { store.state.ownedTools.contains($0.id) }?.symbol
    }

    var body: some View {
        TimelineView(.animation(paused: start == nil)) { timeline in
            let now = timeline.date
            let elapsed = start.map { now.timeIntervalSince($0) }
            let amount: Double = {
                guard let elapsed else { return 0 }
                var value = elapsed / Self.fade
                if let end { value = min(value, end.timeIntervalSince(now) / Self.fade) }
                return max(0, min(1, value))
            }()
            FigureView(worn: store.state.wornClothes, heldTool: heldTool,
                       danceTime: elapsed, danceAmount: amount)
        }
        .contentShape(Rectangle())
        .onTapGesture { tap() }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Tippen lässt das Männchen tanzen")
        .onAppear { if alwaysDance && start == nil { start = Date() } }
        .onChange(of: alwaysDance) { _, on in
            if on {
                if start == nil { start = Date() }
                end = nil
            } else if start != nil {
                end = Date().addingTimeInterval(Self.fade)
            }
        }
        .task(id: end) {
            guard let stop = end else { return }
            let wait = stop.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000)) }
            guard !Task.isCancelled, end == stop, !alwaysDance else { return }
            start = nil
            end = nil
        }
    }

    private func tap() {
        Haptics.tap()
        guard !alwaysDance else { return }
        let now = Date()
        if start == nil || (end.map { $0 <= now } ?? false) { start = now }
        end = max(end ?? now, now.addingTimeInterval(Self.tapDuration))
    }
}

/// Schalter, mit dem das Männchen dauerhaft tanzt.
struct DanceToggle: View {
    @AppStorage("figureDancing") private var alwaysDance = false

    var body: some View {
        Toggle(isOn: $alwaysDance) {
            Label("Tanzen", systemImage: "music.note")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
        }
        .toggleStyle(.switch)
        .tint(Theme.accent)
        .fixedSize()
    }
}
