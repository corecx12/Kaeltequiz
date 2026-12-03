import Foundation
import SwiftUI

/// Spiellogik und Speicherung. Der Spielstand wird nach jeder Änderung
/// sofort auf das Gerät geschrieben.
@MainActor
final class GameStore: ObservableObject {
    static let coinsFirstTry = 10
    static let coinsWithJoker = 5
    static let coinsRepeat = 5
    static let coinsWrong = -5
    static let examBonus = 150
    static let examMaxJokers = 2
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

        var loadedState = GameState()
        if let data = try? Data(contentsOf: saveURL) {
            if let loaded = try? JSONDecoder().decode(GameState.self, from: data), loaded.isValid {
                loadedState = loaded
            } else {
                // Defekte Datei nicht stillschweigend überschreiben, sondern beiseitelegen.
                let backup = dir.appendingPathComponent("spielstand-defekt-\(Int(Date().timeIntervalSince1970)).json")
                try? fm.copyItem(at: saveURL, to: backup)
            }
        }
        let needsMigration = loadedState.formatVersion < GameState.currentFormat
        loadedState.migrate()
        state = loadedState
        if needsMigration { save() }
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

    var currentExamSet: [Question] {
        guard let p = currentProgress else { return [] }
        return bank.examSet(stage: stageIndex, set: p.examSet)
    }

    var currentPresented: PresentedQuestion? { currentProgress?.current }

    var currentQuestion: Question? {
        guard let id = currentPresented?.questionID else { return nil }
        return bank.question(id)
    }

    var currentTitle: String {
        state.allCompleted ? "Kälteprofi" : Stages.all[stageIndex].title
    }

    var isExam: Bool { currentProgress?.phase == .exam }

    /// Coins für eine beantwortete Frage (Stufe bzw. Runde der Schande).
    func coinDelta(for presented: PresentedQuestion, correct: Bool) -> Int {
        if !correct { return presented.shielded ? 0 : Self.coinsWrong }
        if presented.revealed { return 0 }
        if presented.isRepeat { return Self.coinsRepeat }
        return presented.jokerUsed ? Self.coinsWithJoker : Self.coinsFirstTry
    }

    private func addCoins(_ delta: Int, to p: inout StageProgress) {
        p.points += delta
        state.coins = max(0, state.coins + delta)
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
                p.phase = .examIntro
            }
        case .exam:
            let set = bank.examSet(stage: stageIndex, set: p.examSet)
            if p.examIndex < set.count {
                let q = set[p.examIndex]
                let wrong = Array(q.wrong.shuffled().prefix(Self.optionsWrongCount))
                p.current = PresentedQuestion(questionID: q.id, options: (wrong + [q.correct]).shuffled(),
                                              isRepeat: false)
            } else {
                finishExam(&p)
            }
        case .shameIntro, .examIntro, .examReview, .result, .completed:
            break
        }

        state.stages[stageIndex] = p
        save()
    }

    /// Antwort auswählen. In Stufe und Runde der Schande wird sofort ausgewertet,
    /// in der Prüfung kann die Auswahl bis „Weiter“ noch geändert werden.
    @discardableResult
    func answer(_ option: String) -> Bool? {
        guard !state.allCompleted else { return nil }
        var p = state.stages[stageIndex]
        guard var cur = p.current, let q = bank.question(cur.questionID),
              !cur.hidden.contains(option) else { return nil }

        if p.phase == .exam {
            cur.selected = option
            p.current = cur
            state.stages[stageIndex] = p
            save()
            return nil
        }

        guard cur.selected == nil, option != cur.firstWrong else { return nil }
        let correct = option == q.correct

        // Zweite Chance: erste falsche Antwort wird markiert, ohne Abzug noch einmal wählen.
        if !correct && cur.secondChance && cur.firstWrong == nil {
            cur.firstWrong = option
            p.mistakes += 1
            p.current = cur
            state.stages[stageIndex] = p
            save()
            return false
        }

        cur.selected = option
        addCoins(coinDelta(for: cur, correct: correct), to: &p)

        if correct {
            if !cur.isRepeat && !cur.revealed { p.firstTryCorrect += 1 }
        } else {
            p.mistakes += 1
            if !cur.isRepeat && !cur.shielded && !p.shameQueue.contains(q.id) {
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
            if p.shameQueue.isEmpty { p.phase = .examIntro }
        case .exam:
            p.examRecords.append(ExamRecord(questionID: q.id, options: cur.options, selected: selected))
            p.examIndex += 1
            if p.examIndex >= bank.examSet(stage: stageIndex, set: p.examSet).count {
                finishExam(&p)
            }
        case .shameIntro, .examIntro, .examReview, .result, .completed:
            break
        }

        state.stages[stageIndex] = p
        if p.phase == .main || p.phase == .shame || p.phase == .exam {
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

    /// Startet einen neuen Prüfungsversuch mit dem nächsten Fragensatz.
    /// Nach allen 5 Sätzen beginnen die Sätze von vorn, mit neu gemischten Antworten.
    func startExam() {
        guard !state.allCompleted else { return }
        var p = state.stages[stageIndex]
        guard p.phase == .examIntro else { return }
        p.examSet = p.examAttempts % QuestionBank.examSetCount
        p.examAttempts += 1
        p.examIndex = 0
        p.examRecords = []
        p.examJokersUsed = 0
        p.current = nil
        p.phase = .exam
        state.stages[stageIndex] = p
        ensureCurrentQuestion()
    }

    /// Nach der Auswertung: bestanden → Beförderung, sonst zurück zum Prüfungsstart.
    func finishExamReview() {
        guard !state.allCompleted, state.stages[stageIndex].phase == .examReview else { return }
        state.stages[stageIndex].phase = state.stages[stageIndex].examPassed ? .result : .examIntro
        save()
    }

    /// Beförderung bestätigt: Stufe abschließen, nächste freischalten.
    func acknowledgeResult() {
        guard !state.allCompleted, state.stages[stageIndex].phase == .result else { return }
        state.stages[stageIndex].phase = .completed
        state.currentStage += 1
        save()
    }

    private func finishMainRound(_ p: inout StageProgress) {
        if p.shameQueue.isEmpty {
            p.phase = .examIntro
        } else {
            p.shameTotal = p.shameQueue.count
            p.phase = .shameIntro
        }
    }

    private func finishExam(_ p: inout StageProgress) {
        let total = bank.examSet(stage: stageIndex, set: p.examSet).count
        let passed = total > 0 && p.examRecords.count == total && p.examCorrectCount == total
        if passed && !p.examPassed {
            p.examPassed = true
            addCoins(Self.examBonus, to: &p)
        }
        p.current = nil
        p.phase = .examReview
    }

    // MARK: - Werkzeuge als Joker

    enum ToolAvailability: Equatable {
        case available, used, notInExam, noTip, nothingToRemove, answered, limitReached, onePerQuestion
    }

    func availability(of tool: ToolItem) -> ToolAvailability {
        guard let p = currentProgress, let cur = p.current, let q = currentQuestion else { return .answered }
        let exam = p.phase == .exam
        if !exam && (cur.selected != nil || cur.firstWrong != nil) { return .answered }
        if exam {
            if !tool.effect.usableInExam { return .notInExam }
            if p.examJokersUsed >= Self.examMaxJokers { return .limitReached }
        } else {
            if p.phase != .main { return .used }
            if p.toolsUsed.contains(tool.id) { return .used }
        }
        if cur.jokerUsed { return .onePerQuestion }
        let effect = tool.effect
        let removable = cur.options.filter { $0 != q.correct && !cur.hidden.contains($0) }
        let removes = effect.eliminate > 0 || effect.reveal
        // In der Prüfung wirkt nur der Streich-Teil.
        if exam && removable.isEmpty { return .nothingToRemove }
        let onlyTip = effect.tip && !removes && !effect.shield && !effect.secondChance
        if !exam && onlyTip && q.tip == nil { return .noTip }
        if !exam && removes && removable.isEmpty && !effect.tip && !effect.shield && !effect.secondChance {
            return .nothingToRemove
        }
        return .available
    }

    /// Setzt ein Werkzeug ein. In der Prüfung ist es danach verbraucht.
    func useTool(_ tool: ToolItem) {
        guard availability(of: tool) == .available, state.ownedTools.contains(tool.id) else { return }
        var p = state.stages[stageIndex]
        guard var cur = p.current, let q = bank.question(cur.questionID) else { return }

        let effect = tool.effect
        let exam = p.phase == .exam
        let removable = cur.options.filter { $0 != q.correct && !cur.hidden.contains($0) }.shuffled()
        let count = effect.reveal ? removable.count : effect.eliminate
        for option in removable.prefix(count) {
            cur.hidden.append(option)
            if cur.selected == option { cur.selected = nil }
        }
        if effect.reveal { cur.revealed = true }
        if !exam {
            if effect.tip && q.tip != nil { cur.tipShown = true }
            if effect.shield { cur.shielded = true }
            if effect.secondChance { cur.secondChance = true }
        }
        cur.jokerUsed = true

        if p.phase == .exam {
            p.examJokersUsed += 1
            state.ownedTools.removeAll { $0 == tool.id }
        } else {
            p.toolsUsed.append(tool.id)
        }
        p.current = cur
        state.stages[stageIndex] = p
        save()
    }

    // MARK: - Würth

    func canAfford(_ price: Int) -> Bool { state.coins >= price }

    @discardableResult
    func buyTool(_ tool: ToolItem) -> Bool {
        guard !state.ownedTools.contains(tool.id), state.coins >= tool.price else { return false }
        state.coins -= tool.price
        state.ownedTools.append(tool.id)
        save()
        return true
    }

    @discardableResult
    func buyClothing(_ item: ClothingItem) -> Bool {
        guard !state.ownedClothes.contains(item.id), state.coins >= item.price else { return false }
        state.coins -= item.price
        state.ownedClothes.append(item.id)
        wear(item)
        return true
    }

    func isWorn(_ item: ClothingItem) -> Bool { state.wornClothes.contains(item.id) }

    func toggleWear(_ item: ClothingItem) {
        guard state.ownedClothes.contains(item.id) else { return }
        if isWorn(item) {
            state.wornClothes.removeAll { $0 == item.id }
            save()
        } else {
            wear(item)
        }
    }

    /// Zieht ein Teil an. Pro Körperstelle nur ein Teil (z. B. Helm ersetzt Cap).
    private func wear(_ item: ClothingItem) {
        state.wornClothes.removeAll { Catalog.clothing($0)?.slot == item.slot }
        state.wornClothes.append(item.id)
        save()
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
        return PresentedQuestion(questionID: q.id, options: options, isRepeat: isRepeat)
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
        imported.migrate()
        // Unbekannte Fragen und Artikel (z. B. aus einer anderen App-Version) entfernen.
        for i in imported.stages.indices {
            if let cur = imported.stages[i].current, bank.question(cur.questionID) == nil {
                imported.stages[i].current = nil
            }
            imported.stages[i].shameQueue.removeAll { bank.question($0) == nil }
            imported.stages[i].examRecords.removeAll { bank.question($0.questionID) == nil }
        }
        imported.coins = max(0, imported.coins)
        imported.ownedTools.removeAll { Catalog.tool($0) == nil }
        imported.ownedClothes.removeAll { Catalog.clothing($0) == nil }
        imported.wornClothes.removeAll { !imported.ownedClothes.contains($0) }
        state = imported
        save()
    }
}
