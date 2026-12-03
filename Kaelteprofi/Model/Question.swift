import Foundation

/// Eine Quizfrage. Stufenfragen haben mindestens 6 falsche Antworten und einen Tipp,
/// Prüfungsfragen mindestens 3. Angezeigt werden immer 3 falsche Antworten.
struct Question: Codable, Identifiable, Hashable {
    let id: String
    let category: String
    let question: String
    let correct: String
    let wrong: [String]
    let explanation: String
    let tip: String?
}

struct StageInfo: Identifiable {
    let index: Int
    let title: String
    let difficulty: String
    let file: String
    let examFile: String
    let examTitle: String
    let symbol: String
    /// Text auf dem Ergebnisbildschirm nach bestandener Prüfung.
    let promotion: String

    var id: Int { index }
}

enum Stages {
    static let all: [StageInfo] = [
        StageInfo(index: 0, title: "Azubi", difficulty: "Sehr leicht",
                  file: "stufe1_azubi", examFile: "pruefung1_azubi",
                  examTitle: "Abschlussprüfung Azubi", symbol: "graduationcap.fill",
                  promotion: "Befördert zum Junggesellen!"),
        StageInfo(index: 1, title: "Junggeselle", difficulty: "Leicht",
                  file: "stufe2_junggeselle", examFile: "pruefung2_junggeselle",
                  examTitle: "Abschlussprüfung Junggeselle", symbol: "wrench.and.screwdriver.fill",
                  promotion: "Befördert zum Monteur!"),
        StageInfo(index: 2, title: "Monteur", difficulty: "Normal",
                  file: "stufe3_monteur", examFile: "pruefung3_monteur",
                  examTitle: "Abschlussprüfung Monteur", symbol: "snowflake",
                  promotion: "Befördert zum Obermonteur!"),
        StageInfo(index: 3, title: "Obermonteur", difficulty: "Schwer",
                  file: "stufe4_obermonteur", examFile: "pruefung4_obermonteur",
                  examTitle: "Meisterprüfung", symbol: "star.fill",
                  promotion: "Meisterprüfung bestanden!")
    ]

    static var count: Int { all.count }
}

/// Lädt Stufen- und Prüfungsfragen aus dem App-Bundle.
final class QuestionBank {
    static let shared = QuestionBank()
    static let examSetCount = 5
    static let examSetSize = 20

    let stages: [[Question]]
    let exams: [[Question]]
    private let byID: [String: Question]

    init(bundle: Bundle = .main) {
        func load(_ file: String) -> [Question] {
            guard let url = bundle.url(forResource: file, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let questions = try? JSONDecoder().decode([Question].self, from: data)
            else { return [] }
            return questions
        }
        stages = Stages.all.map { load($0.file) }
        exams = Stages.all.map { load($0.examFile) }
        var map: [String: Question] = [:]
        for list in stages + exams {
            for q in list { map[q.id] = q }
        }
        byID = map
    }

    func questions(forStage index: Int) -> [Question] {
        guard stages.indices.contains(index) else { return [] }
        return stages[index]
    }

    /// Die 20 Fragen eines Prüfungssatzes (0–4).
    func examSet(stage: Int, set: Int) -> [Question] {
        guard exams.indices.contains(stage) else { return [] }
        let all = exams[stage]
        let start = set * Self.examSetSize
        guard start < all.count else { return [] }
        return Array(all[start..<min(start + Self.examSetSize, all.count)])
    }

    func question(_ id: String) -> Question? { byID[id] }

    var totalCount: Int { stages.reduce(0) { $0 + $1.count } }
}
