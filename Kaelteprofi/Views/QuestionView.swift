import SwiftUI

struct QuestionView: View {
    @EnvironmentObject private var store: GameStore
    var onExit: () -> Void

    var body: some View {
        Group {
            if let presented = store.currentPresented,
               let question = store.currentQuestion,
               let progress = store.currentProgress,
               let info = store.currentStageInfo {
                QuestionContent(presented: presented,
                                question: question,
                                progress: progress,
                                info: info,
                                questionCount: store.stageQuestions.count,
                                onExit: onExit)
                    .id(presented.questionID + "|" + presented.options.joined(separator: "|"))
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .opacity))
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { store.ensureCurrentQuestion() }
    }
}

private struct QuestionContent: View {
    @EnvironmentObject private var store: GameStore

    let presented: PresentedQuestion
    let question: Question
    let progress: StageProgress
    let info: StageInfo
    let questionCount: Int
    var onExit: () -> Void

    private var isShame: Bool { progress.phase == .shame }
    private var answered: Bool { presented.selected != nil }
    private var answeredCorrectly: Bool { presented.selected == question.correct }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width >= 700

            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    TopBar(title: isShame ? "Runde der Schande" : info.title,
                           trailing: "\(store.state.totalPoints) P",
                           trailingColor: isShame ? Theme.shame : Theme.accent,
                           onBack: onExit)
                    progressHeader
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)

                if wide {
                    HStack(alignment: .top, spacing: 24) {
                        ScrollView {
                            VStack(spacing: 16) {
                                questionCard
                                if answered && !answeredCorrectly { explanationCard }
                            }
                            .padding(.bottom, 20)
                        }
                        .frame(maxWidth: .infinity)
                        ScrollView {
                            answersList
                                .padding(.bottom, 20)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 24)
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            questionCard
                            answersList
                            if answered && !answeredCorrectly { explanationCard }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                        .frame(maxWidth: 680)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if answered {
                    nextBar
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: answered)
    }

    // MARK: Fortschritt

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if isShame {
                    Label("Noch \(progress.shameQueue.count) offen", systemImage: "flame.fill")
                        .foregroundStyle(Theme.shame)
                } else {
                    Text("Frage \(min(progress.mainIndex + 1, questionCount)) von \(questionCount)")
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Text("Stufe \(info.index + 1) · \(info.difficulty)")
                    .foregroundStyle(Theme.textSecondary)
            }
            .font(.subheadline.weight(.semibold))

            ProgressView(value: progressValue)
                .tint(isShame ? Theme.shame : Theme.accent)
                .scaleEffect(x: 1, y: 1.6, anchor: .center)
        }
    }

    private var progressValue: Double {
        if isShame {
            guard progress.shameTotal > 0 else { return 0 }
            let cleared = progress.shameTotal - progress.shameQueue.count
                + ((answered && answeredCorrectly) ? 1 : 0)
            return min(1, max(0, Double(cleared) / Double(progress.shameTotal)))
        }
        guard questionCount > 0 else { return 0 }
        let done = progress.mainIndex + (answered ? 1 : 0)
        return min(1, Double(done) / Double(questionCount))
    }

    // MARK: Frage

    private var questionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(question.category)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Theme.accentSoft))
                if presented.isRepeat {
                    Text("Wiederholung")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.shame)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Theme.wrongSoft))
                }
            }
            Text(question.question)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
        .card()
    }

    private var answersList: some View {
        VStack(spacing: 12) {
            ForEach(Array(presented.options.enumerated()), id: \.offset) { index, option in
                AnswerButton(letter: ["A", "B", "C", "D", "E", "F"][index % 6],
                             text: option,
                             state: state(for: option)) {
                    select(option)
                }
                .disabled(answered)
            }
        }
    }

    private func state(for option: String) -> AnswerButton.AnswerState {
        guard let selected = presented.selected else { return .idle }
        if option == question.correct { return .correct }
        if option == selected { return .wrong }
        return .dimmed
    }

    private func select(_ option: String) {
        guard !answered else { return }
        if let correct = store.answer(option) {
            Haptics.result(correct: correct)
        }
    }

    // MARK: Erklärung

    private var explanationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Richtig wäre:", systemImage: "lightbulb.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.correct)
            Text(question.correct)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            Text(question.explanation)
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .card(Theme.correctSoft.opacity(0.6))
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    // MARK: Weiter

    private var nextBar: some View {
        let delta = store.pointsDelta(for: presented, correct: answeredCorrectly)
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(answeredCorrectly ? "Richtig!" : "Leider falsch")
                    .font(.headline)
                    .foregroundStyle(answeredCorrectly ? Theme.correct : Theme.wrong)
                Text("\(delta.signedPoints) Punkte")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 8)
            Button {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.25)) { store.next() }
            } label: {
                HStack(spacing: 6) {
                    Text("Weiter")
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(PrimaryButtonStyle(color: answeredCorrectly ? Theme.correct : Theme.accent))
            .frame(maxWidth: 220)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }
}

struct AnswerButton: View {
    enum AnswerState { case idle, correct, wrong, dimmed }

    let letter: String
    let text: String
    let state: AnswerState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(letter)
                    .font(.headline.weight(.bold))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(badgeBackground))
                    .foregroundStyle(badgeForeground)
                Text(text)
                    .font(.body.weight(.medium))
                    .foregroundStyle(textColor)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let icon {
                    Image(systemName: icon)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(minHeight: 60)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(borderColor, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .opacity(state == .dimmed ? 0.5 : 1)
        .animation(.easeInOut(duration: 0.2), value: state)
    }

    private var icon: String? {
        switch state {
        case .correct: return "checkmark.circle.fill"
        case .wrong: return "xmark.circle.fill"
        default: return nil
        }
    }

    private var background: Color {
        switch state {
        case .correct: return Theme.correct
        case .wrong: return Theme.wrong
        default: return Theme.card
        }
    }

    private var borderColor: Color {
        switch state {
        case .correct: return Theme.correct
        case .wrong: return Theme.wrong
        default: return Theme.border
        }
    }

    private var textColor: Color {
        switch state {
        case .correct, .wrong: return .white
        default: return Theme.textPrimary
        }
    }

    private var badgeBackground: Color {
        switch state {
        case .correct, .wrong: return .white.opacity(0.25)
        default: return Theme.accentSoft
        }
    }

    private var badgeForeground: Color {
        switch state {
        case .correct, .wrong: return .white
        default: return Theme.accent
        }
    }
}
