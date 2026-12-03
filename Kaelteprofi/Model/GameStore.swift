import Foundation
import SwiftUI

/// Spiellogik und Speicherung. Der Spielstand wird nach jeder Änderung
/// sofort auf das Gerät geschrieben.
@MainActor
final class GameStore: ObservableObject {
    // Grundwerte für Azubi; in höheren Stufen mit ×1,5 / ×2 / ×2,5 multipliziert.
    static let baseFirstTry = 10
    static let baseWithJoker = 5
    static let baseRepeat = 5
    static let baseWrong = -5
    static let baseExamBonus = 150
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

    // MARK: - Coins je Stufe

    static func scaled(_ base: Int, stage: Int) -> Int {
        let factors = Catalog.stageFactors
        let f = factors[min(max(stage, 0), factors.count - 1)]
        return Int((Double(base) * f).rounded(.toNearestOrAwayFromZero))
    }

    var coinsFirstTry: Int { Self.scaled(Self.baseFirstTry, stage: stageIndex) }
    var coinsWithJoker: Int { Self.scaled(Self.baseWithJoker, stage: stageIndex) }
    var coinsRepeat: Int { Self.scaled(Self.baseRepeat, stage: stageIndex) }
    var coinsWrong: Int { Self.scaled(Self.baseWrong, stage: stageIndex) }
    var examBonus: Int { Self.scaled(Self.baseExamBonus, stage: stageIndex) }

    /// Coins für eine beantwortete Frage (Stufe bzw. Runde der Schande).
    func coinDelta(for presented: PresentedQuestion, correct: Bool) -> Int {
        if !correct { return presented.shielded ? 0 : coinsWrong }
        if presented.revealed { return 0 }
        if presented.isRepeat { return coinsRepeat }
        return presented.jokerUsed ? coinsWithJoker : coinsFirstTry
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
        if p.phase == .exam {
            prepareExam(&p)
            state.stages[stageIndex] = p
            save()
            return
        }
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
        case .shameIntro, .exam, .examIntro, .examReview, .result, .completed:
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
            syncExam(&p)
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
        if isExam {
            goToExamQuestion((currentProgress?.examIndex ?? 0) + 1)
            return
        }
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
        case .shameIntro, .exam, .examIntro, .examReview, .result, .completed:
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
        p.examPresented = []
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
            addCoins(examBonus, to: &p)
        }
        p.current = nil
        p.examPresented = []
        p.phase = .examReview
    }

    // MARK: - Prüfung: Fragen vor- und zurückspringen

    /// Stellt alle Fragen des Versuchs bereit (auch für Spielstände, die mitten
    /// in einer Prüfung der Vorversion gespeichert wurden).
    private func prepareExam(_ p: inout StageProgress) {
        let set = bank.examSet(stage: stageIndex, set: p.examSet)
        guard !set.isEmpty else {
            finishExam(&p)
            return
        }
        if p.examPresented.map(\.questionID) != set.map(\.id) {
            p.examPresented = set.enumerated().map { index, q in
                if index < p.examRecords.count, p.examRecords[index].questionID == q.id {
                    let record = p.examRecords[index]
                    return PresentedQuestion(questionID: q.id, options: record.options,
                                             selected: record.selected, isRepeat: false)
                }
                if let cur = p.current, cur.questionID == q.id { return cur }
                let wrong = Array(q.wrong.shuffled().prefix(Self.optionsWrongCount))
                return PresentedQuestion(questionID: q.id, options: (wrong + [q.correct]).shuffled(),
                                         isRepeat: false)
            }
            p.examRecords = []
        }
        p.examIndex = min(max(0, p.examIndex), set.count - 1)
        syncExam(&p)
        p.current = p.examPresented[p.examIndex]
    }

    /// Überträgt die angezeigte Frage zurück in die Liste der Prüfungsfragen.
    private func syncExam(_ p: inout StageProgress) {
        guard p.phase == .exam, p.examPresented.indices.contains(p.examIndex),
              let cur = p.current, cur.questionID == p.examPresented[p.examIndex].questionID else { return }
        p.examPresented[p.examIndex] = cur
    }

    func goToExamQuestion(_ index: Int) {
        guard isExam else { return }
        var p = state.stages[stageIndex]
        syncExam(&p)
        guard p.examPresented.indices.contains(index) else { return }
        p.examIndex = index
        p.current = p.examPresented[index]
        state.stages[stageIndex] = p
        save()
    }

    func previousExamQuestion() {
        goToExamQuestion((currentProgress?.examIndex ?? 0) - 1)
    }

    var examAllAnswered: Bool {
        guard let p = currentProgress, p.phase == .exam, !p.examPresented.isEmpty else { return false }
        return p.examPresented.allSatisfy { $0.selected != nil }
    }

    /// Gibt die Prüfung ab – nur möglich, wenn alle Fragen beantwortet sind.
    func submitExam() {
        guard isExam else { return }
        var p = state.stages[stageIndex]
        syncExam(&p)
        guard !p.examPresented.isEmpty, p.examPresented.allSatisfy({ $0.selected != nil }) else { return }
        p.examRecords = p.examPresented.map {
            ExamRecord(questionID: $0.questionID, options: $0.options, selected: $0.selected ?? "")
        }
        finishExam(&p)
        state.stages[stageIndex] = p
        save()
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
            if let i = state.ownedTools.firstIndex(of: tool.id) { state.ownedTools.remove(at: i) }
        } else {
            p.toolsUsed.append(tool.id)
        }
        p.current = cur
        syncExam(&p)
        state.stages[stageIndex] = p
        save()
    }

    // MARK: - Würth

    func canAfford(_ price: Int) -> Bool { state.coins >= price }

    /// Anzahl gekaufter bzw. geschenkter Exemplare eines Werkzeugs.
    func toolCount(_ tool: ToolItem) -> Int { state.ownedTools.filter { $0 == tool.id }.count }

    /// Werkzeuge kann man mehrfach besitzen; in der Prüfung wird je Einsatz eins verbraucht.
    @discardableResult
    func buyTool(_ tool: ToolItem) -> Bool {
        guard state.coins >= tool.price else { return false }
        state.coins -= tool.price
        state.ownedTools.append(tool.id)
        save()
        return true
    }

    @discardableResult
    func buyClothing(_ item: ClothingItem) -> Bool {
        guard !state.ownedClothes.contains(item.id), isUnlocked(item), state.coins >= item.price else { return false }
        state.coins -= item.price
        state.ownedClothes.append(item.id)
        wear(item)
        return true
    }

    func isWorn(_ item: ClothingItem) -> Bool { state.wornClothes.contains(item.id) }

    /// Kleidung einer Stufe ist ab Erreichen dieser Stufe kaufbar.
    func isUnlocked(_ item: ClothingItem) -> Bool {
        state.allCompleted || item.stage <= state.currentStage
    }

    // MARK: - Urkunden

    func isUnlocked(_ certificate: CertificateItem) -> Bool {
        state.stages.indices.contains(certificate.stage) && state.stages[certificate.stage].examPassed
    }

    func owns(_ certificate: CertificateItem) -> Bool { state.ownedCertificates.contains(certificate.id) }

    /// Kauft eine Urkunde und schenkt 3 zufällige Werkzeuge (ohne Lecksucher).
    /// Gibt die geschenkten Werkzeuge zurück oder nil, wenn der Kauf nicht möglich war.
    func buyCertificate(_ certificate: CertificateItem) -> [ToolItem]? {
        guard isUnlocked(certificate), !owns(certificate), state.coins >= certificate.price else { return nil }
        state.coins -= certificate.price
        state.ownedCertificates.append(certificate.id)
        let pool = Catalog.giftableTools
        let gifts = (0..<Catalog.certificateGiftCount).compactMap { _ in pool.randomElement() }
        state.ownedTools.append(contentsOf: gifts.map(\.id))
        save()
        return gifts
    }

    static let playerNameMaxLength = 20

    /// Angezeigter Name des Männchens.
    var displayName: String { state.playerName.isEmpty ? "Ohne Namen" : state.playerName }

    func setPlayerName(_ name: String) {
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.playerNameMaxLength))
        guard trimmed != state.playerName else { return }
        state.playerName = trimmed
        save()
    }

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
        imported.ownedCertificates.removeAll { Catalog.certificate($0) == nil }
        state = imported
        save()
    }
}
