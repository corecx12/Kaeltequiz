import SwiftUI

/// Das Männchen der Würth-Werkstatt. Startet in Unterhose, gekaufte
/// Kleidung wird darübergezeichnet. Gezeichnet in einem 200 × 380 Raster.
struct FigureView: View {
    var worn: [String]

    private static let skin = Color(red: 0.96, green: 0.80, blue: 0.67)
    private static let skinShade = Color(red: 0.89, green: 0.70, blue: 0.57)
    private static let hair = Color(red: 0.92, green: 0.77, blue: 0.38)
    private static let dark = Color(red: 0.15, green: 0.17, blue: 0.21)

    var body: some View {
        Canvas { ctx, size in
            let scale = min(size.width / 200, size.height / 380)
            ctx.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 380 * scale) / 2)
            ctx.scaleBy(x: scale, y: scale)
            draw(&ctx)
        }
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let names = worn.compactMap { Catalog.clothing($0)?.name }
        return names.isEmpty ? "Männchen in Unterhose" : "Männchen mit " + names.joined(separator: ", ")
    }

    private func has(_ id: String) -> Bool { worn.contains(id) }

    private func rr(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous)
    }

    private func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
    }

    private func dome(from left: CGFloat, to right: CGFloat, base: CGFloat, top: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: left, y: base))
        p.addQuadCurve(to: CGPoint(x: right, y: base), control: CGPoint(x: (left + right) / 2, y: top))
        p.closeSubpath()
        return p
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let skin = Self.skin
        // Körper
        ctx.fill(rr(66, 232, 28, 122, 12), with: .color(skin))
        ctx.fill(rr(106, 232, 28, 122, 12), with: .color(skin))
        ctx.fill(rr(38, 104, 22, 100, 11), with: .color(skin))
        ctx.fill(rr(140, 104, 22, 100, 11), with: .color(skin))
        ctx.fill(rr(62, 98, 76, 108, 20), with: .color(skin))
        ctx.fill(rr(91, 84, 18, 20, 4), with: .color(Self.skinShade))
        ctx.fill(ellipse(62, 350, 36, 14), with: .color(skin))
        ctx.fill(ellipse(102, 350, 36, 14), with: .color(skin))

        // Unterhose (Boxershorts)
        let shorts = Color(red: 0.55, green: 0.77, blue: 1.0)
        ctx.fill(rr(62, 192, 76, 48, 8), with: .color(shorts))
        var fly = Path()
        fly.move(to: CGPoint(x: 100, y: 200))
        fly.addLine(to: CGPoint(x: 100, y: 230))
        ctx.stroke(fly, with: .color(.white.opacity(0.7)), lineWidth: 2)

        // Kopf
        ctx.fill(ellipse(62, 50, 10, 18), with: .color(Self.skinShade))
        ctx.fill(ellipse(128, 50, 10, 18), with: .color(Self.skinShade))
        ctx.fill(ellipse(68, 26, 64, 66), with: .color(skin))
        ctx.fill(ellipse(87, 55, 7, 7), with: .color(Self.dark))
        ctx.fill(ellipse(106, 55, 7, 7), with: .color(Self.dark))
        var mouth = Path()
        mouth.move(to: CGPoint(x: 91, y: 73))
        mouth.addQuadCurve(to: CGPoint(x: 109, y: 73), control: CGPoint(x: 100, y: 81))
        ctx.stroke(mouth, with: .color(Self.dark), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        // Blonder Boxerschnitt: kurz, oben etwas voller
        var hair = Path()
        hair.move(to: CGPoint(x: 68, y: 52))
        hair.addQuadCurve(to: CGPoint(x: 132, y: 52), control: CGPoint(x: 100, y: 4))
        hair.addQuadCurve(to: CGPoint(x: 68, y: 52), control: CGPoint(x: 100, y: 34))
        ctx.fill(hair, with: .color(Self.hair))

        // Kleidung
        if has("tshirt") {
            let c = Color(red: 0.29, green: 0.33, blue: 0.39)
            ctx.fill(rr(36, 102, 26, 42, 10), with: .color(c))
            ctx.fill(rr(138, 102, 26, 42, 10), with: .color(c))
            ctx.fill(rr(60, 98, 80, 102, 18), with: .color(c))
            ctx.fill(ellipse(88, 94, 24, 12), with: .color(Self.skinShade))
        }
        if has("latzhose") {
            let c = Color(red: 0.12, green: 0.23, blue: 0.37)
            ctx.fill(rr(62, 186, 76, 54, 8), with: .color(c))
            ctx.fill(rr(64, 230, 32, 122, 8), with: .color(c))
            ctx.fill(rr(104, 230, 32, 122, 8), with: .color(c))
            ctx.fill(rr(74, 128, 52, 64, 6), with: .color(c))
            ctx.fill(rr(76, 100, 8, 32, 3), with: .color(c))
            ctx.fill(rr(116, 100, 8, 32, 3), with: .color(c))
            ctx.fill(rr(88, 142, 24, 16, 3), with: .color(.white.opacity(0.15)))
            ctx.fill(rr(68, 296, 24, 22, 5), with: .color(.black.opacity(0.25)))
            ctx.fill(rr(108, 296, 24, 22, 5), with: .color(.black.opacity(0.25)))
        }
        if has("arbeitsjacke") {
            let c = Color(red: 0.18, green: 0.44, blue: 0.69)
            let stripe = Color(red: 0.99, green: 0.88, blue: 0.28)
            ctx.fill(rr(34, 102, 28, 102, 12), with: .color(c))
            ctx.fill(rr(138, 102, 28, 102, 12), with: .color(c))
            ctx.fill(rr(58, 98, 40, 112, 14), with: .color(c))
            ctx.fill(rr(102, 98, 40, 112, 14), with: .color(c))
            for x in [58, 102] as [CGFloat] { ctx.fill(rr(x, 168, 40, 6), with: .color(stripe)) }
            for x in [34, 138] as [CGFloat] { ctx.fill(rr(x, 168, 28, 6), with: .color(stripe)) }
        }
        if has("werkzeugguertel") {
            let leather = Color(red: 0.49, green: 0.29, blue: 0.12)
            ctx.fill(rr(58, 190, 84, 10, 3), with: .color(leather))
            ctx.fill(rr(94, 188, 12, 14, 2), with: .color(Color(white: 0.75)))
            ctx.fill(rr(124, 196, 24, 30, 5), with: .color(leather))
            ctx.fill(rr(54, 196, 20, 24, 5), with: .color(leather))
            ctx.fill(rr(130, 184, 4, 14, 1), with: .color(Color(red: 0.86, green: 0.15, blue: 0.15)))
            ctx.fill(rr(138, 186, 4, 12, 1), with: .color(Color(white: 0.6)))
        }

        // Hände (Haut oder Handschuhe)
        let glove = Color(red: 0.96, green: 0.62, blue: 0.04)
        for x in [39, 139] as [CGFloat] {
            if has("handschuhe") {
                ctx.fill(rr(x - 1, 192, 24, 10, 3), with: .color(glove.opacity(0.85)))
                ctx.fill(ellipse(x, 198, 22, 24), with: .color(glove))
            } else {
                ctx.fill(ellipse(x, 198, 22, 22), with: .color(skin))
            }
        }

        if has("sicherheitsschuhe") {
            for x in [58, 100] as [CGFloat] {
                ctx.fill(rr(x, 342, 42, 24, 9), with: .color(Self.dark))
                ctx.fill(rr(x, 360, 42, 6, 3), with: .color(Color(white: 0.55)))
                ctx.fill(rr(x + 26, 346, 12, 10, 4), with: .color(Color(white: 0.4)))
            }
        }

        if has("schutzbrille") {
            var band = Path()
            band.move(to: CGPoint(x: 66, y: 57))
            band.addLine(to: CGPoint(x: 134, y: 57))
            ctx.stroke(band, with: .color(Self.dark), lineWidth: 3)
            let lens = rr(80, 49, 40, 15, 6)
            ctx.fill(lens, with: .color(Color(red: 0.55, green: 0.85, blue: 0.95).opacity(0.55)))
            ctx.stroke(lens, with: .color(Self.dark), lineWidth: 2)
        }

        let muff = Color(red: 0.86, green: 0.15, blue: 0.15)
        if has("gehoerschutz") {
            var arc = Path()
            arc.move(to: CGPoint(x: 64, y: 54))
            arc.addQuadCurve(to: CGPoint(x: 136, y: 54), control: CGPoint(x: 100, y: -8))
            ctx.stroke(arc, with: .color(muff), lineWidth: 6)
        }

        if has("helm") {
            let yellow = Color(red: 0.98, green: 0.80, blue: 0.08)
            ctx.fill(dome(from: 62, to: 138, base: 50, top: -10), with: .color(yellow))
            ctx.fill(rr(54, 44, 92, 9, 4), with: .color(yellow))
            ctx.fill(rr(97, 10, 6, 36, 3), with: .color(.white.opacity(0.35)))
        } else if has("cap") {
            let navy = Color(red: 0.14, green: 0.20, blue: 0.33)
            ctx.fill(dome(from: 66, to: 134, base: 46, top: 2), with: .color(navy))
            ctx.fill(rr(100, 40, 48, 8, 4), with: .color(navy))
        }

        if has("gehoerschutz") {
            ctx.fill(rr(55, 44, 16, 28, 7), with: .color(muff))
            ctx.fill(rr(129, 44, 16, 28, 7), with: .color(muff))
        }
    }
}
