import SwiftUI

/// Gemeinsamer Aufbau der Zwischenbildschirme.
private struct InfoScreen<Content: View>: View {
    var title: String
    var coins: Int?
    var onExit: (() -> Void)?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            if let onExit {
                TopBar(title: title, coins: coins, onBack: onExit)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
            }
            ScrollView {
                VStack(spacing: 22) { content }
                    .padding(20)
                    .frame(maxWidth: 600)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct BigIcon: View {
    var symbol: String
    var color: Color
    var background: Color

    var body: some View {
        ZStack {
            Circle().fill(background)
            Image(systemName: symbol)
                .font(.system(size: 54, weight: .bold))
                .foregroundStyle(color)
        }
        .frame(width: 120, height: 120)
        .padding(.top, 24)
    }
}

private func ruleRow(_ symbol: String, _ text: String, _ color: Color) -> some View {
    HStack(alignment: .top, spacing: 12) {
        Image(systemName: symbol)
            .foregroundStyle(color)
            .frame(width: 24)
        Text(text)
            .foregroundStyle(Theme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
    }
}

private func statRow(_ label: String, _ value: String, _ color: Color) -> some View {
    HStack {
        Text(label)
            .foregroundStyle(Theme.textSecondary)
        Spacer()
        Text(value)
            .font(.headline.monospacedDigit())
            .foregroundStyle(color)
    }
    .padding(.horizontal, 18)
    .padding(.vertical, 14)
}

/// Hinweis vor der Runde der Schande.
struct ShameIntroView: View {
    @EnvironmentObject private var store: GameStore
    var onStart: () -> Void
    var onExit: () -> Void

    var body: some View {
        let count = store.currentProgress?.shameQueue.count ?? 0
        InfoScreen(title: store.currentStageInfo?.title ?? "", coins: store.state.coins, onExit: onExit) {
            BigIcon(symbol: "flame.fill", color: Theme.shame, background: Theme.wrongSoft)

            Text("Runde der Schande")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(Theme.shame)
                .multilineTextAlignment(.center)

            Text(count == 1
                 ? "Eine Frage hast du falsch beantwortet."
                 : "\(count) Fragen hast du falsch beantwortet.")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 14) {
                ruleRow("arrow.triangle.2.circlepath", "Die richtige Antwort bleibt gleich, die falschen Antworten werden ausgetauscht.", Theme.shame)
                ruleRow("checkmark.seal.fill", "Erst wenn alle Fragen sitzen, geht es zur Abschlussprüfung.", Theme.shame)
                ruleRow("wrench.and.screwdriver", "In der Runde der Schande gibt es keine Werkzeuge.", Theme.shame)
                ruleRow("c.circle.fill", "Richtig: \(store.coinsRepeat.signedPoints) Coins · Falsch: \(store.coinsWrong.signedPoints) Coins", Theme.shame)
            }
            .padding(18)
            .card()

            Button(action: onStart) {
                Label("Los geht's", systemImage: "flame.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: Theme.shame))
        }
    }
}

/// Start der Abschlussprüfung, auch nach einem nicht bestandenen Versuch.
struct ExamIntroView: View {
    @EnvironmentObject private var store: GameStore
    var onStart: () -> Void
    var onExit: () -> Void

    var body: some View {
        let info = store.currentStageInfo
        let progress = store.currentProgress
        let attempts = progress?.examAttempts ?? 0
        let usableTools = Catalog.tools.filter {
            store.state.ownedTools.contains($0.id) && $0.effect.usableInExam
        }

        InfoScreen(title: info?.title ?? "", coins: store.state.coins, onExit: onExit) {
            BigIcon(symbol: "doc.text.magnifyingglass", color: Theme.exam, background: Theme.examSoft)

            VStack(spacing: 8) {
                Text(attempts == 0 ? "Alle Fragen geschafft!" : "Neuer Versuch")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Text(info?.examTitle ?? "Abschlussprüfung")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.exam)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 14) {
                ruleRow("list.number", "\(QuestionBank.examSetSize) Fragen aus dieser Stufe, etwas schwerer als bisher.", Theme.exam)
                ruleRow("checkmark.seal.fill", "Bestanden ist die Prüfung nur, wenn alle \(QuestionBank.examSetSize) Antworten richtig sind.", Theme.exam)
                ruleRow("arrow.left.arrow.right", "Du kannst zwischen den Fragen vor- und zurückspringen und Antworten ändern. Abgeben geht, wenn alle beantwortet sind.", Theme.exam)
                ruleRow("eye.slash", "Ob du richtig liegst, siehst du erst in der Auswertung am Ende – mit Erklärungen.", Theme.exam)
                ruleRow("arrow.triangle.2.circlepath", "Nicht bestanden? Jeder neue Versuch bringt komplett andere Fragen.", Theme.exam)
                ruleRow("wrench.and.screwdriver", "Höchstens \(GameStore.examMaxJokers) Werkzeuge (nur Streich-Werkzeuge). Eingesetzte Werkzeuge sind danach verbraucht.", Theme.exam)
                ruleRow("c.circle.fill", "Bestanden: \(store.examBonus.signedPoints) Coins Bonus. Für einzelne Fragen gibt es keine Coins.", Theme.exam)
            }
            .padding(18)
            .card()

            if attempts > 0 {
                Text("Bisherige Versuche: \(attempts)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            Text(usableTools.isEmpty
                 ? "Du hast keine Streich-Werkzeuge dabei. Bei Würth kannst du welche kaufen."
                 : "Dabei: " + usableTools.map { tool in
                     let count = store.toolCount(tool)
                     return count > 1 ? "\(tool.name) ×\(count)" : tool.name
                 }.joined(separator: ", "))
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Button(action: onStart) {
                Label(attempts == 0 ? "Prüfung starten" : "Prüfung wiederholen", systemImage: "pencil.and.list.clipboard")
            }
            .buttonStyle(PrimaryButtonStyle(color: Theme.exam))
        }
    }
}

/// Auswertung der Prüfung mit allen Fragen und Erklärungen.
struct ExamReviewView: View {
    @EnvironmentObject private var store: GameStore
    var onContinue: () -> Void
    var onExit: () -> Void

    var body: some View {
        let progress = store.currentProgress ?? StageProgress()
        let info = store.currentStageInfo
        let total = progress.examRecords.count
        let correct = progress.examCorrectCount
        let passed = progress.examPassed && correct == total

        InfoScreen(title: info?.examTitle ?? "", coins: store.state.coins, onExit: nil) {
            BigIcon(symbol: passed ? "checkmark.seal.fill" : "xmark.seal.fill",
                    color: passed ? Theme.correct : Theme.wrong,
                    background: passed ? Theme.correctSoft : Theme.wrongSoft)

            VStack(spacing: 8) {
                Text(passed ? "Bestanden!" : "Nicht bestanden")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(passed ? Theme.correct : Theme.wrong)
                Text("\(correct) von \(total) richtig")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if passed {
                    CoinLabel(amount: store.examBonus, font: .headline, signed: true)
                        .foregroundStyle(Theme.textPrimary)
                } else {
                    Text("Alle Antworten müssen stimmen. Schau dir die Erklärungen an – der nächste Versuch bringt neue Fragen.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }

            Button(action: passed ? onContinue : onExit) {
                Label(passed ? "Zur Beförderung" : "Zur Übersicht",
                      systemImage: passed ? "arrow.right" : "house.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: passed ? Theme.correct : Theme.exam))

            VStack(spacing: 12) {
                ForEach(Array(progress.examRecords.enumerated()), id: \.offset) { index, record in
                    if let q = store.bank.question(record.questionID) {
                        ReviewCard(number: index + 1, question: q, selected: record.selected)
                    }
                }
            }

            Button(action: passed ? onContinue : onExit) {
                Label(passed ? "Zur Beförderung" : "Zur Übersicht",
                      systemImage: passed ? "arrow.right" : "house.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: passed ? Theme.correct : Theme.exam))
        }
        .onAppear { Haptics.result(correct: passed) }
    }
}

private struct ReviewCard: View {
    let number: Int
    let question: Question
    let selected: String

    private var isCorrect: Bool { selected == question.correct }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(isCorrect ? Theme.correct : Theme.wrong)
                Text("Frage \(number) · \(question.category)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            Text(question.question)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if !isCorrect {
                answerLine("Deine Antwort", selected, Theme.wrong)
            }
            answerLine("Richtig", question.correct, Theme.correct)
            Text(question.explanation)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card(isCorrect ? Theme.card : Theme.wrongSoft.opacity(0.5))
    }

    private func answerLine(_ label: String, _ text: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
            Text(text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Beförderung nach bestandener Abschlussprüfung.
struct StageResultView: View {
    @EnvironmentObject private var store: GameStore
    let stageIndex: Int
    var onContinue: () -> Void
    var onExit: () -> Void

    var body: some View {
        let info = Stages.all[stageIndex]
        let progress = store.state.stages[stageIndex]
        let count = store.bank.questions(forStage: stageIndex).count
        let isLast = stageIndex == Stages.count - 1

        InfoScreen(title: info.title, coins: nil, onExit: nil) {
            BigIcon(symbol: "trophy.fill", color: Theme.correct, background: Theme.correctSoft)

            VStack(spacing: 8) {
                Text("\(info.examTitle) bestanden")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                Text(info.promotion)
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 0) {
                statRow("Coins in dieser Stufe", progress.points.signedPoints, Theme.coin)
                Divider()
                statRow("Beim ersten Versuch richtig", "\(progress.firstTryCorrect) / \(count)", Theme.correct)
                Divider()
                statRow("Fehler in der Stufe", "\(progress.mistakes)", Theme.wrong)
                Divider()
                statRow("Prüfungsversuche", "\(progress.examAttempts)", Theme.exam)
                Divider()
                statRow("Coin-Guthaben", "\(store.state.coins)", Theme.textPrimary)
            }
            .card()

            VStack(spacing: 12) {
                Button(action: onContinue) {
                    Label(isLast ? "Abschließen" : "Nächste Stufe starten",
                          systemImage: isLast ? "flag.checkered" : "arrow.right")
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.correct))

                if !isLast {
                    Button("Zur Übersicht", action: onExit)
                        .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
        .onAppear { Haptics.result(correct: true) }
    }
}

/// Platzhalter nach allen vier Stufen. Wird später ausgebaut.
struct FinalView: View {
    @EnvironmentObject private var store: GameStore
    var onExit: () -> Void

    var body: some View {
        InfoScreen(title: "", coins: nil, onExit: nil) {
            BigIcon(symbol: "crown.fill", color: Theme.accent, background: Theme.accentSoft)

            Text("Du bist Kälteprofi!")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            Text("Alle Stufen und die Meisterprüfung geschafft.")
                .font(.title3)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                Text("Insgesamt verdient")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase)
                CoinLabel(amount: store.state.totalEarned, font: .system(size: 44, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .card()

            Text("Weitere Inhalte folgen in einem späteren Update.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Button("Zur Übersicht", action: onExit)
                .buttonStyle(PrimaryButtonStyle())
        }
    }
}
