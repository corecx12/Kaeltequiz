import Foundation

enum StagePhase: String, Codable {
    /// Die 50 Fragen der Stufe werden beantwortet.
    case main
    /// Hinweisbildschirm vor der Runde der Schande.
    case shameIntro
    /// Runde der Schande: falsch beantwortete Fragen werden wiederholt.
    case shame
    /// Hinweisbildschirm vor der Abschlussprüfung (auch nach nicht bestandener Prüfung).
    case examIntro
    /// Abschlussprüfung läuft.
    case exam
    /// Auswertung der Prüfung mit Erklärungen.
    case examReview
    /// Prüfung bestanden, Beförderung wird angezeigt.
    case result
    /// Stufe abgeschlossen und bestätigt.
    case completed
}

private extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        (try? decodeIfPresent(T.self, forKey: key)) ?? fallback
    }
}

/// Die gerade angezeigte Frage, inklusive der gemischten Antworten.
/// Wird mitgespeichert, damit nach dem Schließen der App exakt
/// derselbe Zustand wieder erscheint.
struct PresentedQuestion: Codable, Equatable {
    var questionID: String
    var options: [String]
    var selected: String?
    var isRepeat: Bool
    /// Durch Werkzeuge gestrichene falsche Antworten.
    var hidden: [String] = []
    var tipShown = false
    var shielded = false
    /// Für diese Frage wurde ein Werkzeug eingesetzt (höchstens eins pro Frage).
    var jokerUsed = false
    /// Zweite Chance ist aktiv.
    var secondChance = false
    /// Erste, falsche Antwort bei aktiver Zweiter Chance.
    var firstWrong: String? = nil
    /// Die richtige Antwort wurde durch ein Werkzeug gezeigt.
    var revealed = false

    init(questionID: String, options: [String], selected: String? = nil, isRepeat: Bool) {
        self.questionID = questionID
        self.options = options
        self.selected = selected
        self.isRepeat = isRepeat
    }

    enum CodingKeys: String, CodingKey {
        case questionID, options, selected, isRepeat, hidden, tipShown, shielded, jokerUsed,
             secondChance, firstWrong, revealed
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        questionID = try c.decode(String.self, forKey: .questionID)
        options = try c.decode([String].self, forKey: .options)
        selected = try c.decodeIfPresent(String.self, forKey: .selected)
        isRepeat = c.value(.isRepeat, false)
        hidden = c.value(.hidden, [])
        tipShown = c.value(.tipShown, false)
        shielded = c.value(.shielded, false)
        jokerUsed = c.value(.jokerUsed, false)
        secondChance = c.value(.secondChance, false)
        firstWrong = try? c.decodeIfPresent(String.self, forKey: .firstWrong)
        revealed = c.value(.revealed, false)
    }
}

/// Eine beantwortete Prüfungsfrage für die Auswertung am Ende.
struct ExamRecord: Codable, Equatable {
    var questionID: String
    var options: [String]
    var selected: String
}

struct StageProgress: Codable, Equatable {
    var phase: StagePhase = .main
    var mainIndex = 0
    var shameQueue: [String] = []
    var shameTotal = 0
    /// In dieser Stufe verdiente Coins (Summe aller Gutschriften und Abzüge).
    var points = 0
    var firstTryCorrect = 0
    var mistakes = 0
    var current: PresentedQuestion? = nil
    /// Zuletzt angezeigte falsche Antworten je Frage.
    var lastWrong: [String: [String]] = [:]
    /// Alle bisher angezeigten falschen Antworten je Frage.
    var usedWrong: [String: [String]] = [:]
    /// In dieser Stufe bereits eingesetzte Werkzeuge (je Werkzeug einmal pro Stufe).
    var toolsUsed: [String] = []

    // Abschlussprüfung
    var examPassed = false
    /// Anzahl begonnener Prüfungsversuche.
    var examAttempts = 0
    /// Fragensatz des laufenden bzw. letzten Versuchs (0–4).
    var examSet = 0
    var examIndex = 0
    var examRecords: [ExamRecord] = []
    var examJokersUsed = 0
    /// Alle Fragen des laufenden Versuchs mit gemischten Antworten und Auswahl,
    /// damit man zwischen den Fragen hin- und herspringen kann.
    var examPresented: [PresentedQuestion] = []

    init() {}

    enum CodingKeys: String, CodingKey {
        case phase, mainIndex, shameQueue, shameTotal, points, firstTryCorrect, mistakes, current,
             lastWrong, usedWrong, toolsUsed, examPassed, examAttempts, examSet, examIndex,
             examRecords, examJokersUsed, examPresented
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        phase = c.value(.phase, .main)
        mainIndex = c.value(.mainIndex, 0)
        shameQueue = c.value(.shameQueue, [])
        shameTotal = c.value(.shameTotal, 0)
        points = c.value(.points, 0)
        firstTryCorrect = c.value(.firstTryCorrect, 0)
        mistakes = c.value(.mistakes, 0)
        current = try? c.decodeIfPresent(PresentedQuestion.self, forKey: .current)
        lastWrong = c.value(.lastWrong, [:])
        usedWrong = c.value(.usedWrong, [:])
        toolsUsed = c.value(.toolsUsed, [])
        examPassed = c.value(.examPassed, false)
        examAttempts = c.value(.examAttempts, 0)
        examSet = c.value(.examSet, 0)
        examIndex = c.value(.examIndex, 0)
        examRecords = c.value(.examRecords, [])
        examJokersUsed = c.value(.examJokersUsed, 0)
        examPresented = c.value(.examPresented, [])
    }

    var examAnsweredCount: Int { examPresented.filter { $0.selected != nil }.count }

    var examCorrectCount: Int {
        examRecords.filter { QuestionBank.shared.question($0.questionID)?.correct == $0.selected }.count
    }
}

struct GameState: Codable, Equatable {
    static let currentFormat = 3

    var formatVersion = GameState.currentFormat
    var currentStage = 0
    var stages: [StageProgress] = Array(repeating: StageProgress(), count: Stages.count)
    /// Coin-Guthaben, nie unter 0.
    var coins = 0
    var ownedTools: [String] = []
    var ownedClothes: [String] = []
    var wornClothes: [String] = []
    var ownedCertificates: [String] = []
    /// Selbst vergebener Name des Männchens (leer = noch keiner).
    var playerName = ""

    init() {}

    enum CodingKeys: String, CodingKey {
        case formatVersion, currentStage, stages, coins, ownedTools, ownedClothes, wornClothes, ownedCertificates, playerName
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        formatVersion = c.value(.formatVersion, 1)
        currentStage = c.value(.currentStage, 0)
        stages = try c.decode([StageProgress].self, forKey: .stages)
        coins = c.value(.coins, 0)
        ownedTools = c.value(.ownedTools, [])
        ownedClothes = c.value(.ownedClothes, [])
        wornClothes = c.value(.wornClothes, [])
        ownedCertificates = c.value(.ownedCertificates, [])
        playerName = c.value(.playerName, "")
    }

    /// Summe der in allen Stufen verdienten Coins.
    var totalEarned: Int { stages.reduce(0) { $0 + $1.points } }
    var allCompleted: Bool { currentStage >= Stages.count }

    var isValid: Bool {
        stages.count == Stages.count && currentStage >= 0 && currentStage <= Stages.count
    }

    var isFresh: Bool { self == GameState() }

    /// Bringt Spielstände älterer App-Versionen auf den aktuellen Stand.
    mutating func migrate() {
        guard formatVersion < GameState.currentFormat else { return }
        if formatVersion < 2 {
            // Punkte werden 1:1 zu Coins, abgeschlossene Stufen ohne Prüfung
            // müssen die Abschlussprüfung nachholen.
            coins = max(0, totalEarned)
            var firstPending: Int?
            for i in stages.indices where !stages[i].examPassed {
                if stages[i].phase == .completed || stages[i].phase == .result {
                    stages[i].phase = .examIntro
                    stages[i].current = nil
                    if firstPending == nil { firstPending = i }
                }
            }
            if let first = firstPending {
                currentStage = min(currentStage, first)
            }
        }
        if formatVersion < 3 {
            // Kleidung gibt es jetzt je Stufe; bisherige Teile werden zur Azubi-Ausführung.
            func upgrade(_ ids: [String]) -> [String] {
                var result: [String] = []
                for id in ids {
                    let new = Catalog.clothing(id) != nil ? id : "\(id)-1"
                    if !result.contains(new) { result.append(new) }
                }
                return result
            }
            ownedClothes = upgrade(ownedClothes)
            wornClothes = upgrade(wornClothes)
        }
        formatVersion = GameState.currentFormat
    }
}

/// Format der exportierten Spielstand-Datei.
struct SaveFile: Codable {
    var app: String
    var formatVersion: Int
    var exportedAt: Date
    var state: GameState

    static let appIdentifier = "Kaelteprofi"
}
