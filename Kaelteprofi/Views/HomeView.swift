import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: GameStore
    var onPlay: () -> Void
    @State private var showSettings = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                titleCard
                stageList
                playButton
            }
            .padding(20)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Kälteprofi")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Das Kältetechnik-Quiz")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
            }
            .accessibilityLabel("Einstellungen")
        }
        .padding(.top, 8)
    }

    private var titleCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Theme.accent, Theme.accent.opacity(0.7)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: store.state.allCompleted ? "crown.fill"
                                  : Stages.all[store.stageIndex].symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text("Dein Titel")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase)
                Text(store.currentTitle)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("Punkte")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase)
                Text("\(store.state.totalPoints)")
                    .font(.title.weight(.bold).monospacedDigit())
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(18)
        .card()
    }

    private var stageList: some View {
        VStack(spacing: 12) {
            ForEach(Stages.all) { info in
                StageRow(info: info,
                         status: status(of: info.index),
                         progress: store.state.stages[info.index],
                         questionCount: store.bank.questions(forStage: info.index).count)
            }
        }
    }

    private var playButton: some View {
        Button(action: onPlay) {
            Label(playLabel, systemImage: store.state.allCompleted ? "flag.checkered" : "play.fill")
        }
        .buttonStyle(PrimaryButtonStyle())
        .padding(.top, 4)
    }

    private var playLabel: String {
        if store.state.allCompleted { return "Abschluss ansehen" }
        return store.state.isFresh ? "Quiz starten" : "Weiterspielen"
    }

    private func status(of index: Int) -> StageRow.Status {
        if index < store.stageIndex { return .done }
        if index == store.stageIndex { return .current }
        return .locked
    }
}

struct StageRow: View {
    enum Status { case done, current, locked }

    let info: StageInfo
    let status: Status
    let progress: StageProgress
    let questionCount: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(iconBackground)
                Image(systemName: iconName)
                    .font(.headline)
                    .foregroundStyle(iconForeground)
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text("Stufe \(info.index + 1): \(info.title)")
                    .font(.headline)
                    .foregroundStyle(status == .locked ? Theme.locked : Theme.textPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            if status != .locked {
                Text("\(progress.points) P")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(status == .done ? Theme.correct : Theme.accent)
            }
        }
        .padding(14)
        .card(status == .current ? Theme.card : Theme.cardRaised)
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(status == .current ? Theme.accent : .clear, lineWidth: 2)
        )
        .opacity(status == .locked ? 0.75 : 1)
        .accessibilityElement(children: .combine)
    }

    private var iconName: String {
        switch status {
        case .done: return "checkmark"
        case .current: return info.symbol
        case .locked: return "lock.fill"
        }
    }

    private var iconBackground: Color {
        switch status {
        case .done: return Theme.correctSoft
        case .current: return Theme.accentSoft
        case .locked: return Theme.border.opacity(0.5)
        }
    }

    private var iconForeground: Color {
        switch status {
        case .done: return Theme.correct
        case .current: return Theme.accent
        case .locked: return Theme.locked
        }
    }

    private var subtitle: String {
        switch status {
        case .done:
            return "\(info.difficulty) · abgeschlossen"
        case .locked:
            return "\(info.difficulty) · gesperrt"
        case .current:
            switch progress.phase {
            case .shameIntro, .shame:
                return "Runde der Schande · noch \(progress.shameQueue.count) offen"
            case .result, .completed:
                return "\(info.difficulty) · geschafft"
            case .main:
                return "\(info.difficulty) · \(progress.mainIndex) von \(questionCount)"
            }
        }
    }
}
