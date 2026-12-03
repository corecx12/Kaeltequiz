import Foundation
import SwiftUI

/// Spiellogik und Speicherung. Der Spielstand wird nach jeder Änderung
/// sofort auf das Gerät geschrieben.
@MainActor
final class GameStore: ObservableObject {
    static let pointsFirstTry = 10
    static let pointsRepeat = 5
    static let pointsWrong = -5
    static let optionsWrongCount = 3

    @Published private(set) var state: GameState
    let bank: QuestionBank
    private let saveURL: URL

    init(bank: QuestionBank = .shared) {
        self.bank = bank
        let fm = FileManager.default
        let base = (try? fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                appropriateFor: nil, create: true)) ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("Kaelteprofi", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        saveURL = dir.appendingPathComponent("spielstand.json")

        if let data = try? Data(contentsOf: saveURL) {
            if let loaded = try? JSONDecoder().decode(GameState.self, from: data), loaded.isValid {
                state = loaded
            } else {
                // Defekte Datei nicht stillschweigend überschreiben, sondern beiseitelegen.
                let backup = dir.appendingPathComponent("spielstand-defekt-\(Int(Date().timeIntervalSince1970)).json")
                try? fm.copyItem(at: saveURL, to: backup)
                state = GameState()
            }
        } else {
            state = GameState()
        }
    }

    // MARK: - Abfragen

    var stageIndex: Int { state.currentStage }

    var currentStageInfo: StageInfo? {
        state.allCompleted ? nil : Stages.all[stageIndex]
    }

    var currentProgress: StageProgress? {
        state.allCompleted ? nil : state.stages[stageIndex]
    }

    var stageQuestions: [Question] { bank.questions(forStage: stageIndex) }

    var currentPresented: PresentedQuestion? { currentProgress?.current }

    var currentQuestion: Question? {
        guard let id = currentPresented?.questionID else { return nil }
        return bank.question(id)
    }

    var currentTitle: String {
        state.allCompleted ? "Kälteprofi" : Stages.all[stageIndex].title
    }

    func pointsDelta(for presented: PresentedQuestion, correct: Bool) -> Int {
        if !correct { return Self.pointsWrong }
        return presented.isRepeat ? Self.pointsRepeat : Self.pointsFirstTry
    }

    // MARK: - Ablauf

    /// Sorgt dafür, dass in der aktuellen Phase eine Frage angezeigt wird.
    func ensureCurrentQuestion() {
        guard !state.allCompleted else { return }
        var p = state.stages[stageIndex]
        guard p.current == nil else { return }

        switch p.phase {
        case .main:
            let questions = stageQuestions
            if p.mainIndex < questions.count {
                p.current = present(questions[p.mainIndex], in: &p, isRepeat: false)
            } else {
                finishMainRound(&p)
            }
        case .shame:
            p.shameQueue.removeAll { bank.question($0) == nil }
            if let id = p.shameQueue.first, let q = bank.question(id) {
                p.current = present(q, in: &p, isRepeat: true)
            } else {
                p.phase = .result
            }
        case .shameIntro, .result, .completed:
            break
        }

        state.stages[stageIndex] = p
        save()
    }

    /// Antwort auswählen. Punkte werden sofort verbucht und gespeichert.
    @discardableResult
    func answer(_ option: String) -> Bool? {
        guard !state.allCompleted else { return nil }
        var p = state.stages[stageIndex]
        guard var cur = p.current, cur.selected == nil,
              let q = bank.question(cur.questionID) else { return nil }

        cur.selected = option
        let correct = option == q.correct
        p.points += pointsDelta(for: cur, correct: correct)

        if correct {
            if !cur.isRepeat { p.firstTryCorrect += 1 }
        } else {
            p.mistakes += 1
            if !cur.isRepeat && !p.shameQueue.contains(q.id) {
                p.shameQueue.append(q.id)
            }
        }

        p.current = cur
        state.stages[stageIndex] = p
        save()
        return correct
    }

    /// „Weiter“ nach einer beantworteten Frage.
    func next() {
        guard !state.allCompleted else { return }
        var p = state.stages[stageIndex]
        guard let cur = p.current, let selected = cur.selected,
              let q = bank.question(cur.questionID) else { return }
        let correct = selected == q.correct
        p.current = nil

        switch p.phase {
        case .main:
            p.mainIndex += 1
            if p.mainIndex >= stageQuestions.count {
                finishMainRound(&p)
            }
        case .shame:
            if !p.shameQueue.isEmpty {
                let id = p.shameQueue.removeFirst()
                // Falsch beantwortet: Frage kommt später in dieser Runde noch einmal.
                if !correct { p.shameQueue.append(id) }
            }
            if p.shameQueue.isEmpty { p.phase = .result }
        case .shameIntro, .result, .completed:
            break
        }

        state.stages[stageIndex] = p
        if p.phase == .main || p.phase == .shame {
            ensureCurrentQuestion()
        } else {
            save()
        }
    }

    func startShameRound() {
        guard !state.allCompleted else { return }
        state.stages[stageIndex].phase = .shame
        state.stages[stageIndex].current = nil
        ensureCurrentQuestion()
    }

    /// Ergebnisbildschirm bestätigt: Stufe abschließen, nächste freischalten.
    func acknowledgeResult() {
        guard !state.allCompleted, state.stages[stageIndex].phase == .result else { return }
        state.stages[stageIndex].phase = .completed
        state.currentStage += 1
        save()
    }

    private func finishMainRound(_ p: inout StageProgress) {
        if p.shameQueue.isEmpty {
            p.phase = .result
        } else {
            p.shameTotal = p.shameQueue.count
            p.phase = .shameIntro
        }
    }

    // MARK: - Antworten zusammenstellen

    private func present(_ q: Question, in p: inout StageProgress, isRepeat: Bool) -> PresentedQuestion {
        let used = p.usedWrong[q.id] ?? []
        let wrong = Self.pickWrong(pool: q.wrong, used: used, last: p.lastWrong[q.id])
        p.lastWrong[q.id] = wrong
        var newUsed = used
        for w in wrong where !newUsed.contains(w) { newUsed.append(w) }
        p.usedWrong[q.id] = newUsed
        let options = (wrong + [q.correct]).shuffled()
        return PresentedQuestion(questionID: q.id, options: options, selected: nil, isRepeat: isRepeat)
    }

    /// Wählt 3 falsche Antworten:
    /// 1. bevorzugt solche, die noch nie angezeigt wurden,
    /// 2. sonst eine Mischung – aber nie genau dieselben drei wie beim letzten Mal.
    static func pickWrong(pool: [String], used: [String], last: [String]?) -> [String] {
        var unique: [String] = []
        for w in pool where !unique.contains(w) { unique.append(w) }
        let n = min(optionsWrongCount, unique.count)

        let unused = unique.filter { !used.contains($0) }
        if unused.count >= n {
            return Array(unused.shuffled().prefix(n))
        }

        let lastSet = Set(last ?? [])
        for _ in 0..<50 {
            var pick = unused
            let others = unique.filter { !pick.contains($0) }.shuffled()
            pick.append(contentsOf: others.prefix(n - pick.count))
            if Set(pick) != lastSet || unique.count <= n {
                return pick.shuffled()
            }
        }
        return Array(unique.shuffled().prefix(n))
    }

    // MARK: - Speichern, Export, Import

    private func save() {
        do {
            let data = try JSONEncoder().encode(state)
            try data.write(to: saveURL, options: [.atomic])
        } catch {
            print("Spielstand konnte nicht gespeichert werden: \(error)")
        }
    }

    func exportData() throws -> Data {
        let file = SaveFile(app: SaveFile.appIdentifier, formatVersion: state.formatVersion,
                            exportedAt: Date(), state: state)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(file)
    }

    enum ImportError: LocalizedError {
        case wrongApp, invalid

        var errorDescription: String? {
            switch self {
            case .wrongApp: return "Die Datei ist kein Kälteprofi-Spielstand."
            case .invalid: return "Der Spielstand in der Datei ist beschädigt."
            }
        }
    }

    /// Prüft eine Spielstand-Datei, ohne sie zu übernehmen.
    func decodeImport(_ data: Data) throws -> SaveFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let file = try? decoder.decode(SaveFile.self, from: data) else { throw ImportError.invalid }
        guard file.app == SaveFile.appIdentifier else { throw ImportError.wrongApp }
        guard file.state.isValid else { throw ImportError.invalid }
        return file
    }

    func applyImport(_ file: SaveFile) {
        var imported = file.state
        // Unbekannte Fragen (z. B. aus einer anderen App-Version) entfernen.
        for i in imported.stages.indices {
            if let cur = imported.stages[i].current, bank.question(cur.questionID) == nil {
                imported.stages[i].current = nil
            }
            imported.stages[i].shameQueue.removeAll { bank.question($0) == nil }
        }
        state = imported
        save()
    }
}
