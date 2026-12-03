import SwiftUI

/// Hinweis vor der Runde der Schande.
struct ShameIntroView: View {
    @EnvironmentObject private var store: GameStore
    var onStart: () -> Void
    var onExit: () -> Void

    var body: some View {
        let count = store.currentProgress?.shameQueue.count ?? 0
        VStack(spacing: 0) {
            TopBar(title: store.currentStageInfo?.title ?? "", trailing: "\(store.state.totalPoints) P",
                   onBack: onExit)
                .padding(.horizontal, 20)
                .padding(.top, 8)

            ScrollView {
                VStack(spacing: 22) {
                    ZStack {
                        Circle().fill(Theme.wrongSoft)
                        Image(systemName: "flame.fill")
                            .font(.system(size: 54, weight: .bold))
                            .foregroundStyle(Theme.shame)
                    }
                    .frame(width: 120, height: 120)
                    .padding(.top, 30)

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
                        rule("arrow.triangle.2.circlepath", "Die richtige Antwort bleibt gleich, die falschen Antworten werden ausgetauscht.")
                        rule("checkmark.seal.fill", "Erst wenn alle Fragen sitzen, wirst du befördert.")
                        rule("plusminus", "Richtig: \(GameStore.pointsRepeat.signedPoints) Punkte · Falsch: \(GameStore.pointsWrong.signedPoints) Punkte")
                    }
                    .padding(18)
                    .card()

                    Button(action: onStart) {
                        Label("Los geht's", systemImage: "flame.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.shame))
                }
                .padding(20)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func rule(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.shame)
                .frame(width: 24)
            Text(text)
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Ergebnis nach einer abgeschlossenen Stufe.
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

        ScrollView {
            VStack(spacing: 22) {
                ZStack {
                    Circle().fill(Theme.correctSoft)
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundStyle(Theme.correct)
                }
                .frame(width: 120, height: 120)
                .padding(.top, 40)

                VStack(spacing: 8) {
                    Text("Stufe \(stageIndex + 1) geschafft!")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Text(info.promotion)
                        .font(.largeTitle.weight(.heavy))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 0) {
                    statRow("Punkte in dieser Stufe", "\(progress.points)", Theme.accent)
                    Divider()
                    statRow("Beim ersten Versuch richtig", "\(progress.firstTryCorrect) / \(count)", Theme.correct)
                    Divider()
                    statRow("Fehler insgesamt", "\(progress.mistakes)", Theme.wrong)
                    Divider()
                    statRow("Gesamtpunkte", "\(store.state.totalPoints)", Theme.textPrimary)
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
            .padding(20)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .onAppear { Haptics.result(correct: true) }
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
}

/// Platzhalter nach allen vier Stufen. Wird später ausgebaut.
struct FinalView: View {
    @EnvironmentObject private var store: GameStore
    var onExit: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                ZStack {
                    Circle().fill(Theme.accentSoft)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundStyle(Theme.accent)
                }
                .frame(width: 120, height: 120)
                .padding(.top, 50)

                Text("Du bist Kälteprofi!")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Alle \(store.bank.totalCount) Fragen gemeistert.")
                    .font(.title3)
                    .foregroundStyle(Theme.textSecondary)

                VStack(spacing: 4) {
                    Text("Gesamtpunkte")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .textCase(.uppercase)
                    Text("\(store.state.totalPoints)")
                        .font(.system(size: 48, weight: .bold).monospacedDigit())
                        .foregroundStyle(Theme.accent)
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
            .padding(20)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }
}
