import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: GameStore
    @AppStorage("darkMode") private var darkMode = false
    /// Gemerkt, damit die App nach dem Schließen wieder im Quiz startet.
    @AppStorage("inQuiz") private var inQuiz = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if inQuiz {
                QuizFlowView(onExit: { setQuiz(false) })
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                HomeView(onPlay: { setQuiz(true) })
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { OrientationPolicy.refresh() }
                    .onChange(of: geo.size) { _, _ in OrientationPolicy.refresh() }
            }
        )
        .preferredColorScheme(darkMode ? .dark : .light)
        .tint(Theme.accent)
    }

    private func setQuiz(_ value: Bool) {
        withAnimation(.easeInOut(duration: 0.3)) { inQuiz = value }
    }
}
