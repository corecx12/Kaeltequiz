import Foundation

enum StagePhase: String, Codable {
    /// Die 50 Fragen der Stufe werden beantwortet.
    case main
    /// Hinweisbildschirm vor der Runde der Schande.
    case shameIntro
    /// Runde der Schande: falsch beantwortete Fragen werden wiederholt.
    case shame
    /// Stufe geschafft, Ergebnisbildschirm wird angezeigt.
    case result
    /// Stufe abgeschlossen und bestätigt.
    case completed
}

/// Die gerade angezeigte Frage, inklusive der gemischten Antworten.
/// Wird mitgespeichert, damit nach dem Schließen der App exakt
/// derselbe Zustand wieder erscheint.
struct PresentedQuestion: Codable, Equatable {
    var questionID: String
    var options: [String]
    var selected: String?
    var isRepeat: Bool
}

struct StageProgress: Codable, Equatable {
    var phase: StagePhase = .main
    var mainIndex: Int = 0
    var shameQueue: [String] = []
    var shameTotal: Int = 0
    var points: Int = 0
    var firstTryCorrect: Int = 0
    var mistakes: Int = 0
    var current: PresentedQuestion? = nil
    /// Zuletzt angezeigte falsche Antworten je Frage.
    var lastWrong: [String: [String]] = [:]
    /// Alle bisher angezeigten falschen Antworten je Frage.
    var usedWrong: [String: [String]] = [:]
}

struct GameState: Codable, Equatable {
    var formatVersion: Int = 1
    var currentStage: Int = 0
    var stages: [StageProgress] = Array(repeating: StageProgress(), count: Stages.count)

    var totalPoints: Int { stages.reduce(0) { $0 + $1.points } }
    var allCompleted: Bool { currentStage >= Stages.count }

    var isValid: Bool {
        stages.count == Stages.count && currentStage >= 0 && currentStage <= Stages.count
    }

    var isFresh: Bool { self == GameState() }
}

/// Format der exportierten Spielstand-Datei.
struct SaveFile: Codable {
    var app: String
    var formatVersion: Int
    var exportedAt: Date
    var state: GameState

    static let appIdentifier = "Kaelteprofi"
}
