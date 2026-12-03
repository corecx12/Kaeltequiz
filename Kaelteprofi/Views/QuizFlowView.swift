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
                case .main, .shame, .exam:
                    QuestionView(onExit: onExit)
                case .shameIntro:
                    ShameIntroView(onStart: { withAnimation { store.startShameRound() } },
                                   onExit: onExit)
                case .examIntro:
                    ExamIntroView(onStart: { withAnimation { store.startExam() } },
                                  onExit: onExit)
                case .examReview:
                    ExamReviewView(onContinue: { withAnimation { store.finishExamReview() } },
                                   onExit: {
                                       store.finishExamReview()
                                       onExit()
                                   })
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
    var coins: Int?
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
                .minimumScaleFactor(0.8)
            Spacer()
            Group {
                if let coins {
                    CoinLabel(amount: coins)
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.coinSoft))
                } else {
                    Color.clear.frame(width: 1, height: 1)
                }
            }
            .frame(minWidth: 90, alignment: .trailing)
        }
    }
}
