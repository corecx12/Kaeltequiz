import Foundation

/// Wirkung eines Werkzeugs als Joker.
enum ToolEffect: String {
    case eliminateOne, eliminateTwo, tip, shield

    var title: String {
        switch self {
        case .eliminateOne: return "Streicht 1 falsche Antwort"
        case .eliminateTwo: return "Streicht 2 falsche Antworten"
        case .tip: return "Zeigt einen Tipp zur Frage"
        case .shield: return "Schutz: Eine falsche Antwort kostet keine Coins und muss nicht wiederholt werden"
        }
    }

    var shortTitle: String {
        switch self {
        case .eliminateOne: return "−1 Antwort"
        case .eliminateTwo: return "−2 Antworten"
        case .tip: return "Tipp"
        case .shield: return "Schutz"
        }
    }

    /// In der Abschlussprüfung sind nur die Streich-Werkzeuge erlaubt.
    var usableInExam: Bool { self == .eliminateOne || self == .eliminateTwo }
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

/// Sortiment der Würth-Werkstatt. Preise sind auf den Verdienst abgestimmt:
/// pro Stufe sind höchstens 500 Coins plus 150 Coins Prüfungsbonus möglich.
enum Catalog {
    static let tools: [ToolItem] = [
        ToolItem(id: "rohrabschneider", name: "Rohrabschneider", symbol: "scissors", price: 40, effect: .eliminateOne),
        ToolItem(id: "entgrater", name: "Entgrater", symbol: "screwdriver.fill", price: 50, effect: .tip),
        ToolItem(id: "taschenlampe", name: "Taschenlampe", symbol: "flashlight.on.fill", price: 60, effect: .tip),
        ToolItem(id: "lecksuchspray", name: "Lecksuchspray", symbol: "drop.fill", price: 70, effect: .eliminateOne),
        ToolItem(id: "biegezange", name: "Biegezange", symbol: "wrench.adjustable.fill", price: 90, effect: .shield),
        ToolItem(id: "boerdelgeraet", name: "Bördelgerät", symbol: "wrench.and.screwdriver.fill", price: 110, effect: .eliminateOne),
        ToolItem(id: "thermometer", name: "Thermometer", symbol: "thermometer.medium", price: 130, effect: .tip),
        ToolItem(id: "zangenamperemeter", name: "Zangenamperemeter", symbol: "bolt.fill", price: 150, effect: .shield),
        ToolItem(id: "loetgeraet", name: "Lötgerät", symbol: "flame.fill", price: 180, effect: .eliminateTwo),
        ToolItem(id: "monteurhilfe", name: "Monteurhilfe", symbol: "gauge.medium", price: 210, effect: .eliminateTwo),
        ToolItem(id: "vakuumpumpe", name: "Vakuumpumpe", symbol: "wind", price: 250, effect: .shield),
        ToolItem(id: "lecksucher", name: "Elektronischer Lecksucher", symbol: "antenna.radiowaves.left.and.right", price: 300, effect: .eliminateTwo)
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
