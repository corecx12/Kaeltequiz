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
    case shirt, pants, jacket, shoes, gloves, glasses, head, ears, belt
}

struct ClothingItem: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let price: Int
    let slot: ClothingSlot
}

/// Sortiment bei Würth. Preise sind auf den Verdienst abgestimmt:
/// pro Stufe sind höchstens 500 Coins plus 150 Coins Prüfungsbonus möglich.
enum Catalog {
    static let tools: [ToolItem] = [
        ToolItem(id: "rohrabschneider", name: "Rohrabschneider", symbol: "scissors", price: 40, effect: ToolEffect(eliminate: 1)),
        ToolItem(id: "entgrater", name: "Entgrater", symbol: "screwdriver.fill", price: 50, effect: ToolEffect(tip: true)),
        ToolItem(id: "taschenlampe", name: "Taschenlampe", symbol: "flashlight.on.fill", price: 60, effect: ToolEffect(eliminate: 1, tip: true)),
        ToolItem(id: "lecksuchspray", name: "Lecksuchspray", symbol: "drop.fill", price: 70, effect: ToolEffect(secondChance: true)),
        ToolItem(id: "biegezange", name: "Biegezange", symbol: "wrench.adjustable.fill", price: 90, effect: ToolEffect(eliminate: 2)),
        ToolItem(id: "boerdelgeraet", name: "Bördelgerät", symbol: "wrench.and.screwdriver.fill", price: 110, effect: ToolEffect(shield: true)),
        ToolItem(id: "thermometer", name: "Thermometer", symbol: "thermometer.medium", price: 130, effect: ToolEffect(eliminate: 2, tip: true)),
        ToolItem(id: "zangenamperemeter", name: "Zangenamperemeter", symbol: "bolt.fill", price: 150, effect: ToolEffect(eliminate: 1, secondChance: true)),
        ToolItem(id: "loetgeraet", name: "Lötgerät", symbol: "flame.fill", price: 180, effect: ToolEffect(tip: true, shield: true)),
        ToolItem(id: "monteurhilfe", name: "Monteurhilfe", symbol: "gauge.medium", price: 210, effect: ToolEffect(eliminate: 2, secondChance: true)),
        ToolItem(id: "vakuumpumpe", name: "Vakuumpumpe", symbol: "wind", price: 250, effect: ToolEffect(eliminate: 2, shield: true)),
        ToolItem(id: "lecksucher", name: "Elektronischer Lecksucher", symbol: "antenna.radiowaves.left.and.right", price: 300, effect: ToolEffect(reveal: true))
    ]

    static let clothes: [ClothingItem] = [
        ClothingItem(id: "cap", name: "Cap", symbol: "sun.max.fill", price: 20, slot: .head),
        ClothingItem(id: "tshirt", name: "T-Shirt", symbol: "tshirt.fill", price: 30, slot: .shirt),
        ClothingItem(id: "handschuhe", name: "Handschuhe", symbol: "hand.raised.fill", price: 30, slot: .gloves),
        ClothingItem(id: "schutzbrille", name: "Schutzbrille", symbol: "eyeglasses", price: 40, slot: .glasses),
        ClothingItem(id: "gehoerschutz", name: "Gehörschutz", symbol: "ear.fill", price: 40, slot: .ears),
        ClothingItem(id: "latzhose", name: "Arbeitshose (Latzhose)", symbol: "figure.stand", price: 60, slot: .pants),
        ClothingItem(id: "werkzeugguertel", name: "Werkzeuggürtel", symbol: "bag.fill", price: 60, slot: .belt),
        ClothingItem(id: "helm", name: "Schutzhelm", symbol: "shield.fill", price: 70, slot: .head),
        ClothingItem(id: "sicherheitsschuhe", name: "Sicherheitsschuhe", symbol: "shoeprints.fill", price: 80, slot: .shoes),
        ClothingItem(id: "arbeitsjacke", name: "Arbeitsjacke", symbol: "tshirt", price: 90, slot: .jacket)
    ]

    static func tool(_ id: String) -> ToolItem? { tools.first { $0.id == id } }
    static func clothing(_ id: String) -> ClothingItem? { clothes.first { $0.id == id } }
}
