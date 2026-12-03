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
    var onExit: () -> Void

    @State private var pendingTool: ToolItem?
    @State private var confirmSubmit = false

    private var isShame: Bool { progress.phase == .shame }
    private var isExam: Bool { progress.phase == .exam }
    /// In Stufe und Schande: Antwort ist ausgewertet. In der Prüfung: eine Antwort ist gewählt.
    private var answered: Bool { presented.selected != nil }
    private var answeredCorrectly: Bool { presented.selected == question.correct }
    private var showFeedback: Bool { answered && !isExam }

    private var tint: Color {
        if isExam { return Theme.exam }
        return isShame ? Theme.shame : Theme.accent
    }

    private var questionCount: Int {
        isExam ? store.currentExamSet.count : store.stageQuestions.count
    }

    private var ownedTools: [ToolItem] {
        Catalog.tools.filter { store.state.ownedTools.contains($0.id) }
    }

    private var showSecondChanceHint: Bool { presented.firstWrong != nil && !answered && !isExam }

    private var showToolBar: Bool { !isShame && !ownedTools.isEmpty && (!answered || isExam) }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width >= 700

            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    TopBar(title: title, coins: store.state.coins, onBack: onExit)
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
                                if presented.tipShown { tipCard }
                                if showSecondChanceHint { secondChanceCard }
                                if showToolBar { toolBar }
                                if showFeedback && !answeredCorrectly { explanationCard }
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
                            if presented.tipShown { tipCard }
                            if showSecondChanceHint { secondChanceCard }
                            answersList
                            if showToolBar { toolBar }
                            if showFeedback && !answeredCorrectly { explanationCard }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                        .frame(maxWidth: 680)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if isExam {
                    examBar
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if answered {
                    nextBar
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: answered)
        .animation(.easeInOut(duration: 0.25), value: presented)
        .alert(item: $pendingTool) { tool in
            Alert(title: Text("\(tool.name) einsetzen?"),
                  message: Text(confirmText(for: tool)),
                  primaryButton: .default(Text("Einsetzen")) {
                      Haptics.tap()
                      withAnimation { store.useTool(tool) }
                  },
                  secondaryButton: .cancel(Text("Abbrechen")))
        }
        .confirmationDialog("Prüfung abgeben?", isPresented: $confirmSubmit, titleVisibility: .visible) {
            Button("Abgeben") {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.25)) { store.submitExam() }
            }
            Button("Weiter prüfen", role: .cancel) { }
        } message: {
            Text("Danach kannst du keine Antwort mehr ändern.")
        }
    }

    private var title: String {
        if isExam { return info.examTitle }
        return isShame ? "Runde der Schande" : info.title
    }

    private func confirmText(for tool: ToolItem) -> String {
        if isExam {
            let left = GameStore.examMaxJokers - progress.examJokersUsed
            let only = tool.effect.eliminate == 1 ? "Streicht 1 falsche Antwort" : "Streicht \(tool.effect.eliminate) falsche Antworten"
            return "\(only) (in der Prüfung wirkt nur das Streichen). Das Werkzeug ist danach verbraucht und muss neu gekauft werden. Noch \(left) von \(GameStore.examMaxJokers) Werkzeugen in dieser Prüfung, höchstens 1 pro Frage."
        }
        let coins = tool.effect.reveal ? "Diese Frage bringt dann 0 Coins." : "Richtig mit Werkzeug gibt \(store.coinsWithJoker.signedPoints) Coins."
        return "\(tool.effect.title). Jedes Werkzeug geht einmal pro Stufe, höchstens 1 Werkzeug pro Frage. \(coins)"
    }

    // MARK: Fortschritt

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if isShame {
                    Label("Noch \(progress.shameQueue.count) offen", systemImage: "flame.fill")
                        .foregroundStyle(Theme.shame)
                } else if isExam {
                    Text("Frage \(min(progress.examIndex + 1, questionCount)) von \(questionCount) · \(progress.examAnsweredCount) beantwortet")
                        .foregroundStyle(Theme.exam)
                } else {
                    Text("Frage \(min(progress.mainIndex + 1, questionCount)) von \(questionCount)")
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Text(isExam ? "Versuch \(progress.examAttempts)" : "Stufe \(info.index + 1) · \(info.difficulty)")
                    .foregroundStyle(Theme.textSecondary)
            }
            .font(.subheadline.weight(.semibold))

            if isExam {
                examNumberStrip
            } else {
                ProgressView(value: progressValue)
                    .tint(tint)
                    .scaleEffect(x: 1, y: 1.6, anchor: .center)
            }
        }
    }

    /// Nummernleiste 1–20: beantwortete Fragen markiert, antippen springt hin.
    private var examNumberStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(progress.examPresented.enumerated()), id: \.offset) { index, item in
                        let current = index == progress.examIndex
                        let done = item.selected != nil
                        Button {
                            Haptics.tap()
                            withAnimation(.easeInOut(duration: 0.2)) { store.goToExamQuestion(index) }
                        } label: {
                            Text("\(index + 1)")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(current ? .white : (done ? Theme.exam : Theme.textSecondary))
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(current ? Theme.exam : (done ? Theme.examSoft : Theme.card)))
                                .overlay(Circle().stroke(done || current ? Theme.exam : Theme.border, lineWidth: 1.5))
                        }
                        .buttonStyle(PressableStyle())
                        .id(index)
                        .accessibilityLabel("Frage \(index + 1)\(done ? ", beantwortet" : ", offen")")
                    }
                }
                .padding(.vertical, 2)
            }
            .onAppear { proxy.scrollTo(progress.examIndex, anchor: .center) }
            .onChange(of: progress.examIndex) { _, newValue in
                withAnimation { proxy.scrollTo(newValue, anchor: .center) }
            }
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
        let index = isExam ? progress.examIndex : progress.mainIndex
        let done = index + (answered && !isExam ? 1 : 0)
        return min(1, Double(done) / Double(questionCount))
    }

    // MARK: Frage

    private var questionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                chip(question.category, Theme.accent, Theme.accentSoft)
                if presented.isRepeat { chip("Wiederholung", Theme.shame, Theme.wrongSoft) }
                if isExam { chip("Prüfung", Theme.exam, Theme.examSoft) }
                if presented.shielded { chip("Schutz aktiv", Theme.correct, Theme.correctSoft) }
                if presented.secondChance { chip("Zweite Chance", Theme.correct, Theme.correctSoft) }
                if presented.revealed { chip("Lösung gezeigt", Theme.coin, Theme.coinSoft) }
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

    private func chip(_ text: String, _ fg: Color, _ bg: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(fg)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(bg))
    }

    private var tipCard: some View {
        Label {
            Text(question.tip ?? "")
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "lightbulb.fill").foregroundStyle(Theme.coin)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card(Theme.coinSoft)
        .transition(.opacity)
    }

    private var secondChanceCard: some View {
        Label {
            Text("Leider falsch – Zweite Chance: Wähle noch einmal, ohne Abzug.")
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "arrow.counterclockwise.circle.fill").foregroundStyle(Theme.correct)
        }
        .font(.subheadline.weight(.semibold))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card(Theme.correctSoft)
        .transition(.opacity)
    }

    private var answersList: some View {
        VStack(spacing: 12) {
            ForEach(Array(presented.options.enumerated()), id: \.offset) { index, option in
                let hidden = presented.hidden.contains(option)
                AnswerButton(letter: ["A", "B", "C", "D", "E", "F"][index % 6],
                             text: option,
                             state: state(for: option)) {
                    select(option)
                }
                .disabled(hidden || showFeedback || option == presented.firstWrong)
                .opacity(hidden ? 0.25 : 1)
                .overlay {
                    if hidden {
                        Capsule().fill(Theme.textSecondary).frame(height: 2).padding(.horizontal, 24)
                    }
                }
            }
        }
    }

    private func state(for option: String) -> AnswerButton.AnswerState {
        if !isExam && option == presented.firstWrong { return .wrong }
        guard let selected = presented.selected else { return .idle }
        if isExam { return option == selected ? .chosen : .idle }
        if option == question.correct { return .correct }
        if option == selected { return .wrong }
        return .dimmed
    }

    private func select(_ option: String) {
        if isExam {
            Haptics.tap()
            store.answer(option)
            return
        }
        guard !answered else { return }
        if let correct = store.answer(option) {
            Haptics.result(correct: correct)
        }
    }

    // MARK: Werkzeuge

    private var toolBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Werkzeuge", systemImage: "wrench.and.screwdriver.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                if isExam {
                    Text("\(progress.examJokersUsed)/\(GameStore.examMaxJokers) eingesetzt")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.exam)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ownedTools) { tool in
                        let availability = store.availability(of: tool)
                        Button {
                            pendingTool = tool
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: tool.symbol)
                                    .font(.title3)
                                    .frame(height: 24)
                                Text(isExam ? "\(tool.effect.shortTitle) ×\(store.toolCount(tool))" : tool.effect.shortTitle)
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .foregroundStyle(availability == .available ? tint : Theme.locked)
                            .padding(.horizontal, 4)
                            .frame(width: 96, height: 60)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(availability == .available ? Theme.card : Theme.cardRaised))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Theme.border, lineWidth: 1))
                        }
                        .buttonStyle(PressableStyle())
                        .disabled(availability != .available)
                        .accessibilityLabel("\(tool.name): \(tool.effect.title)")
                    }
                }
                .padding(.vertical, 2)
            }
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

    // MARK: Prüfung: Zurück / Weiter / Abgeben

    private var examBar: some View {
        let isFirst = progress.examIndex == 0
        let isLast = progress.examIndex >= questionCount - 1
        let open = questionCount - progress.examAnsweredCount
        return VStack(spacing: 8) {
            if isLast && open > 0 {
                Text(open == 1 ? "Noch 1 Frage offen – abgeben geht erst, wenn alle beantwortet sind."
                     : "Noch \(open) Fragen offen – abgeben geht erst, wenn alle beantwortet sind.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    withAnimation(.easeInOut(duration: 0.25)) { store.previousExamQuestion() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left")
                        Text("Zurück")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.locked))
                .disabled(isFirst)
                .opacity(isFirst ? 0.4 : 1)

                if isLast || store.examAllAnswered {
                    Button {
                        confirmSubmit = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                            Text("Abgeben")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.correct))
                    .disabled(!store.examAllAnswered)
                    .opacity(store.examAllAnswered ? 1 : 0.4)
                }

                if !isLast {
                    Button {
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.25)) { store.next() }
                    } label: {
                        HStack(spacing: 6) {
                            Text("Weiter")
                            Image(systemName: "arrow.right")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.exam))
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }

    // MARK: Weiter

    private var nextBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                if isExam {
                    Text("Antwort gewählt")
                        .font(.headline)
                        .foregroundStyle(Theme.exam)
                    Text("Auswertung am Ende der Prüfung")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    Text(answeredCorrectly ? "Richtig!" : "Leider falsch")
                        .font(.headline)
                        .foregroundStyle(answeredCorrectly ? Theme.correct : Theme.wrong)
                    CoinLabel(amount: store.coinDelta(for: presented, correct: answeredCorrectly),
                              font: .subheadline, signed: true)
                        .foregroundStyle(Theme.textSecondary)
                }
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
            .buttonStyle(PrimaryButtonStyle(color: isExam ? Theme.exam
                                            : (answeredCorrectly ? Theme.correct : Theme.accent)))
            .frame(maxWidth: 220)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }
}

struct AnswerButton: View {
    enum AnswerState { case idle, correct, wrong, dimmed, chosen }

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
        case .chosen: return "circle.inset.filled"
        default: return nil
        }
    }

    private var highlighted: Bool { state == .correct || state == .wrong || state == .chosen }

    private var background: Color {
        switch state {
        case .correct: return Theme.correct
        case .wrong: return Theme.wrong
        case .chosen: return Theme.exam
        default: return Theme.card
        }
    }

    private var borderColor: Color {
        switch state {
        case .correct: return Theme.correct
        case .wrong: return Theme.wrong
        case .chosen: return Theme.exam
        default: return Theme.border
        }
    }

    private var textColor: Color { highlighted ? .white : Theme.textPrimary }
    private var badgeBackground: Color { highlighted ? .white.opacity(0.25) : Theme.accentSoft }
    private var badgeForeground: Color { highlighted ? .white : Theme.accent }
}
