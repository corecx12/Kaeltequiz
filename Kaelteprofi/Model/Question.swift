import Foundation

/// Eine Quizfrage. `wrong` enthält mindestens 6 falsche Antworten,
/// aus denen bei jeder Anzeige 3 ausgewählt werden.
struct Question: Codable, Identifiable, Hashable {
    let id: String
    let category: String
    let question: String
    let correct: String
    let wrong: [String]
    let explanation: String
}

struct StageInfo: Identifiable {
    let index: Int
    let title: String
    let difficulty: String
    let file: String
    let symbol: String
    /// Text auf dem Ergebnisbildschirm nach Abschluss dieser Stufe.
    let promotion: String

    var id: Int { index }
}

enum Stages {
    static let all: [StageInfo] = [
        StageInfo(index: 0, title: "Azubi", difficulty: "Sehr leicht",
                  file: "stufe1_azubi", symbol: "graduationcap.fill",
                  promotion: "Befördert zum Junggesellen!"),
        StageInfo(index: 1, title: "Junggeselle", difficulty: "Leicht",
                  file: "stufe2_junggeselle", symbol: "wrench.and.screwdriver.fill",
                  promotion: "Befördert zum Monteur!"),
        StageInfo(index: 2, title: "Monteur", difficulty: "Normal",
                  file: "stufe3_monteur", symbol: "snowflake",
                  promotion: "Befördert zum Obermonteur!"),
        StageInfo(index: 3, title: "Obermonteur", difficulty: "Schwer",
                  file: "stufe4_obermonteur", symbol: "star.fill",
                  promotion: "Du hast den Obermonteur gemeistert!")
    ]

    static var count: Int { all.count }
}

/// Lädt die Fragen der vier Stufen aus dem App-Bundle.
final class QuestionBank {
    static let shared = QuestionBank()

    let stages: [[Question]]
    private let byID: [String: Question]

    init(bundle: Bundle = .main) {
        var loaded: [[Question]] = []
        for info in Stages.all {
            if let url = bundle.url(forResource: info.file, withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let questions = try? JSONDecoder().decode([Question].self, from: data) {
                loaded.append(questions)
            } else {
                loaded.append([])
            }
        }
        stages = loaded
        var map: [String: Question] = [:]
        for list in loaded {
            for q in list { map[q.id] = q }
        }
        byID = map
    }

    func questions(forStage index: Int) -> [Question] {
        guard stages.indices.contains(index) else { return [] }
        return stages[index]
    }

    func question(_ id: String) -> Question? { byID[id] }

    var totalCount: Int { stages.reduce(0) { $0 + $1.count } }
}
