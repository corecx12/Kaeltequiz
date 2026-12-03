import Foundation

/// Wirkung eines Werkzeugs als Joker. Jedes Werkzeug hat eine eigene
/// Kombination, je teurer, desto stärker.
struct ToolEffect: Hashable {
    /// Anzahl falscher Antworten, die gestrichen werden.
    var eliminate = 0
    /// Zeigt den Tipp zur Frage.
    var tip = false
    /// Ist die erste Antwort falsch, darf ohne Abzug noch einmal gewählt werden.
    var secondChance = false
    /// Eine falsche Antwort kostet nichts und kommt nicht in die Runde der Schande.
    var shield = false
    /// Zeigt die richtige Antwort (0 Coins, zählt nicht als „im ersten Versuch richtig“).
    var reveal = false

    var title: String {
        if reveal { return "Zeigt die richtige Antwort (0 Coins)" }
        var parts: [String] = []
        if secondChance { parts.append("Zweite Chance: Ist deine Antwort falsch, darfst du ohne Abzug noch einmal wählen") }
        if shield { parts.append("Schutz: Eine falsche Antwort kostet keine Coins und kommt nicht in die Runde der Schande") }
        if eliminate == 1 { parts.append("streicht 1 falsche Antwort") }
        if eliminate > 1 { parts.append("streicht \(eliminate) falsche Antworten") }
        if tip { parts.append("zeigt einen Tipp") }
        let text = parts.joined(separator: " + ")
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    var shortTitle: String {
        if reveal { return "Lösung" }
        var parts: [String] = []
        if secondChance { parts.append("2. Chance") }
        if shield { parts.append("Schutz") }
        if tip { parts.append("Tipp") }
        if eliminate > 0 { parts.append("−\(eliminate)") }
        return parts.joined(separator: " ")
    }

    /// In der Prüfung sind nur Streich-Werkzeuge erlaubt (ohne Lecksucher);
    /// dort wirkt nur der Streich-Teil.
    var usableInExam: Bool { eliminate > 0 && !reveal }
}

struct ToolItem: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let price: Int
    let effect: ToolEffect
}

enum ClothingSlot: String {
    case shirt, pants, jacket, vest, shoes, gloves, glasses, head, headlamp, ears, belt
}

/// Ein Kleidungsteil in der Ausführung einer Stufe (Farbe und Design je Stufe).
struct ClothingItem: Identifiable, Hashable {
    let id: String
    /// Art des Teils, z. B. „cap“ – gleich für alle Stufen.
    let kind: String
    let name: String
    let symbol: String
    let price: Int
    let slot: ClothingSlot
    /// Stufe (0–3), deren Ausführung das Teil hat und ab der es kaufbar ist.
    let stage: Int
}

/// Urkunde, die nach bestandener Prüfung einer Stufe gekauft werden kann.
struct CertificateItem: Identifiable, Hashable {
    let id: String
    let name: String
    let stage: Int
    let price: Int
}

/// Sortiment bei Würth. Preise sind auf den Verdienst abgestimmt: Ein Durchlauf
/// bringt bei fehlerfreiem Spiel etwa 4.550 Coins, alles zusammen kostet etwa 3.050.
enum Catalog {
    static let tools: [ToolItem] = [
        ToolItem(id: "rohrabschneider", name: "Rohrabschneider", symbol: "scissors", price: 25, effect: ToolEffect(eliminate: 1)),
        ToolItem(id: "entgrater", name: "Entgrater", symbol: "screwdriver.fill", price: 30, effect: ToolEffect(tip: true)),
        ToolItem(id: "taschenlampe", name: "Taschenlampe", symbol: "flashlight.on.fill", price: 40, effect: ToolEffect(eliminate: 1, tip: true)),
        ToolItem(id: "lecksuchspray", name: "Lecksuchspray", symbol: "drop.fill", price: 50, effect: ToolEffect(secondChance: true)),
        ToolItem(id: "biegezange", name: "Biegezange", symbol: "wrench.adjustable.fill", price: 60, effect: ToolEffect(eliminate: 2)),
        ToolItem(id: "boerdelgeraet", name: "Bördelgerät", symbol: "wrench.and.screwdriver.fill", price: 75, effect: ToolEffect(shield: true)),
        ToolItem(id: "thermometer", name: "Thermometer", symbol: "thermometer.medium", price: 85, effect: ToolEffect(eliminate: 2, tip: true)),
        ToolItem(id: "zangenamperemeter", name: "Zangenamperemeter", symbol: "bolt.fill", price: 100, effect: ToolEffect(eliminate: 1, secondChance: true)),
        ToolItem(id: "loetgeraet", name: "Lötgerät", symbol: "flame.fill", price: 115, effect: ToolEffect(tip: true, shield: true)),
        ToolItem(id: "monteurhilfe", name: "Monteurhilfe", symbol: "gauge.medium", price: 130, effect: ToolEffect(eliminate: 2, secondChance: true)),
        ToolItem(id: "vakuumpumpe", name: "Vakuumpumpe", symbol: "wind", price: 150, effect: ToolEffect(eliminate: 2, shield: true)),
        ToolItem(id: "lecksucher", name: "Elektronischer Lecksucher", symbol: "antenna.radiowaves.left.and.right", price: 180, effect: ToolEffect(reveal: true))
    ]

    /// Werkzeuge, die eine Urkunde verschenken kann (ohne Lecksucher).
    static var giftableTools: [ToolItem] { tools.filter { !$0.effect.reveal } }
    static let certificateGiftCount = 3

    private static let clothingKinds: [(id: String, name: String, symbol: String, price: Int, slot: ClothingSlot)] = [
        ("cap", "Cap", "sun.max.fill", 8, .head),
        ("tshirt", "T-Shirt", "tshirt.fill", 10, .shirt),
        ("polo", "Poloshirt", "tshirt.fill", 12, .shirt),
        ("handschuhe", "Handschuhe", "hand.raised.fill", 10, .gloves),
        ("schutzbrille", "Schutzbrille", "eyeglasses", 10, .glasses),
        ("gehoerschutz", "Gehörschutz", "ear.fill", 10, .ears),
        ("stirnlampe", "Stirnlampe", "lightbulb.fill", 12, .headlamp),
        ("warnweste", "Warnweste", "exclamationmark.triangle.fill", 10, .vest),
        ("latzhose", "Arbeitshose (Latzhose)", "figure.stand", 15, .pants),
        ("werkzeugguertel", "Werkzeuggürtel", "bag.fill", 12, .belt),
        ("helm", "Schutzhelm", "shield.fill", 15, .head),
        ("sicherheitsschuhe", "Sicherheitsschuhe", "shoeprints.fill", 15, .shoes),
        ("arbeitsjacke", "Arbeitsjacke", "tshirt", 15, .jacket),
        ("softshelljacke", "Softshelljacke", "wind", 15, .jacket),
        ("kaelteschutzjacke", "Kälteschutzjacke", "snowflake", 18, .jacket)
    ]

    /// Preisfaktor je Stufe, passend zu den steigenden Coins.
    static let stageFactors: [Double] = [1, 1.5, 2, 2.5]

    static let clothes: [ClothingItem] = (0..<4).flatMap { stage in
        clothingKinds.map { k in
            ClothingItem(id: "\(k.id)-\(stage + 1)", kind: k.id, name: k.name, symbol: k.symbol,
                         price: Int((Double(k.price) * stageFactors[stage]).rounded(.toNearestOrAwayFromZero)),
                         slot: k.slot, stage: stage)
        }
    }

    static let certificates: [CertificateItem] = [
        CertificateItem(id: "gesellenbrief", name: "Gesellenbrief", stage: 0, price: 100),
        CertificateItem(id: "monteursurkunde", name: "Monteursurkunde", stage: 1, price: 150),
        CertificateItem(id: "obermonteursurkunde", name: "Obermonteursurkunde", stage: 2, price: 200),
        CertificateItem(id: "meisterbrief", name: "Meisterbrief", stage: 3, price: 250)
    ]

    static func tool(_ id: String) -> ToolItem? { tools.first { $0.id == id } }
    static func clothing(_ id: String) -> ClothingItem? { clothes.first { $0.id == id } }
    static func certificate(_ id: String) -> CertificateItem? { certificates.first { $0.id == id } }
}
