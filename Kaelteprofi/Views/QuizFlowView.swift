import SwiftUI

/// Wählt je nach Phase der aktuellen Stufe den passenden Bildschirm.
struct QuizFlowView: View {
    @EnvironmentObject private var store: GameStore
    var onExit: () -> Void

    var body: some View {
        Group {
            if store.state.allCompleted {
                FinalView(onExit: onExit)
            } else {
                let index = store.stageIndex
                switch store.state.stages[index].phase {
                case .main, .shame:
                    QuestionView(onExit: onExit)
                case .shameIntro:
                    ShameIntroView(onStart: { withAnimation { store.startShameRound() } },
                                   onExit: onExit)
                case .result, .completed:
                    StageResultView(stageIndex: index,
                                    onContinue: { withAnimation { store.acknowledgeResult() } },
                                    onExit: {
                                        store.acknowledgeResult()
                                        onExit()
                                    })
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: store.state.currentStage)
    }
}

struct TopBar: View {
    var title: String
    var trailing: String?
    var trailingColor: Color = Theme.accent
    var onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Übersicht")
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
            }
            Spacer()
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
            Spacer()
            Text(trailing ?? "")
                .font(.headline.monospacedDigit())
                .foregroundStyle(trailingColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(trailing == nil ? .clear : Theme.accentSoft))
                .frame(minWidth: 90, alignment: .trailing)
        }
    }
}
