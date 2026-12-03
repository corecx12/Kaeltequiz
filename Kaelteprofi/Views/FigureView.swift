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
struct FigureView: View {
    var worn: [String]

    private static let skin = Color(red: 0.96, green: 0.80, blue: 0.67)
    private static let skinShade = Color(red: 0.89, green: 0.70, blue: 0.57)
    private static let hair = Color(red: 0.92, green: 0.77, blue: 0.38)
    private static let ink = Color(red: 0.15, green: 0.17, blue: 0.21)

    var body: some View {
        Canvas { ctx, size in
            let scale = min(size.width / 200, size.height / 380)
            ctx.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 380 * scale) / 2)
            ctx.scaleBy(x: scale, y: scale)
            draw(&ctx)
        }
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

    private func draw(_ ctx: inout GraphicsContext) {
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
        ctx.fill(rr(58, 190, 84, 10, 3), with: .color(s.leather))
        ctx.fill(rr(94, 188, 12, 14, 2), with: .color(buckle))
        ctx.fill(rr(124, 196, 24, 30, 5), with: .color(s.leather))
        ctx.fill(rr(54, 196, 20, 24, 5), with: .color(s.leather))
        ctx.fill(rr(130, 184, 4, 14, 1), with: .color(Color(red: 0.86, green: 0.15, blue: 0.15)))
        ctx.fill(rr(138, 186, 4, 12, 1), with: .color(Color(white: 0.6)))
        if s.trim == .stripes || s.trim == .reflectors {
            ctx.fill(rr(124, 206, 24, 3), with: .color(s.accent))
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
