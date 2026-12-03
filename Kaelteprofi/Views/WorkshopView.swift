import SwiftUI

/// Würth: Männchen in der Mitte, links der Kleiderschrank,
/// rechts der Werkzeugeimer.
struct WorkshopView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var sheet: Sheet?

    enum Sheet: String, Identifiable {
        case clothes, tools
        var id: String { rawValue }
    }

    private var ownedTools: [ToolItem] {
        Catalog.tools.filter { store.state.ownedTools.contains($0.id) }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            GeometryReader { geo in
                let wide = geo.size.width > geo.size.height
                VStack(spacing: 16) {
                    header
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom, spacing: wide ? 40 : 14) {
                        Button { sheet = .clothes } label: {
                            VStack(spacing: 8) {
                                WardrobeShape()
                                    .frame(width: wide ? 120 : 92, height: wide ? 190 : 150)
                                Text("Kleiderschrank")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .buttonStyle(PressableStyle())

                        VStack(spacing: 6) {
                            FigureView(worn: store.state.wornClothes)
                                .frame(width: wide ? 160 : 130,
                                       height: min(geo.size.height * 0.55, wide ? 300 : 260))
                            toolsAtFeet
                        }

                        Button { sheet = .tools } label: {
                            VStack(spacing: 8) {
                                BucketView(tools: ownedTools)
                                    .frame(width: wide ? 120 : 92, height: wide ? 150 : 120)
                                Text("Werkzeugeimer")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .buttonStyle(PressableStyle())
                    }
                    .frame(maxWidth: .infinity)
                    Spacer(minLength: 0)
                    Text("Tippe auf den Kleiderschrank oder den Werkzeugeimer, um einzukaufen.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 8)
                }
                .padding(20)
            }
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .clothes: ClothingShopView().environmentObject(store)
            case .tools: ToolShopView().environmentObject(store)
            }
        }
    }

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
            }
            .accessibilityLabel("Schließen")
            Spacer()
            VStack(spacing: 2) {
                Text("Würth")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Kleidung und Werkzeug")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            CoinLabel(amount: store.state.coins)
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(Theme.coinSoft))
        }
    }

    /// Gekaufte Werkzeuge stehen neben dem Männchen.
    private var toolsAtFeet: some View {
        let columns = [GridItem(.adaptive(minimum: 26), spacing: 4)]
        return LazyVGrid(columns: columns, spacing: 4) {
            ForEach(ownedTools) { tool in
                Image(systemName: tool.symbol)
                    .font(.caption)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Theme.accentSoft))
            }
        }
        .frame(width: 140)
        .frame(minHeight: 26)
    }
}

/// Kleiderschrank mit zwei Türen.
private struct WardrobeShape: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(red: 0.55, green: 0.36, blue: 0.20))
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color(red: 0.64, green: 0.43, blue: 0.25))
                    .padding(8)
                Rectangle()
                    .fill(Color(red: 0.42, green: 0.27, blue: 0.15))
                    .frame(width: 3)
                    .padding(.vertical, 8)
                HStack(spacing: 14) {
                    Circle().fill(Color(white: 0.85)).frame(width: 8, height: 8)
                    Circle().fill(Color(white: 0.85)).frame(width: 8, height: 8)
                }
                Image(systemName: "tshirt.fill")
                    .font(.system(size: w * 0.22))
                    .foregroundStyle(.white.opacity(0.35))
                    .offset(y: -h * 0.25)
            }
        }
    }
}

/// Werkzeugeimer, aus dem die gekauften Werkzeuge herausschauen.
private struct BucketView: View {
    var tools: [ToolItem]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .top) {
                // Werkzeuge ragen oben heraus
                HStack(spacing: -6) {
                    ForEach(Array(tools.prefix(6).enumerated()), id: \.offset) { index, tool in
                        Image(systemName: tool.symbol)
                            .font(.system(size: w * 0.2, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                            .rotationEffect(.degrees(Double(index % 2 == 0 ? -14 : 12)))
                    }
                }
                .frame(width: w * 0.8, height: h * 0.32)

                BucketBody()
                    .fill(LinearGradient(colors: [Color(white: 0.62), Color(white: 0.45)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: w, height: h * 0.7)
                    .offset(y: h * 0.3)

                Path { p in
                    p.move(to: CGPoint(x: w * 0.1, y: h * 0.32))
                    p.addQuadCurve(to: CGPoint(x: w * 0.9, y: h * 0.32), control: CGPoint(x: w * 0.5, y: -h * 0.05))
                }
                .stroke(Color(white: 0.35), lineWidth: 3)

                Text("\(tools.count)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white)
                    .offset(y: h * 0.6)
            }
        }
    }
}

private struct BucketBody: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.12, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Shops

private struct ShopRow<Trailing: View>: View {
    var symbol: String
    var title: String
    var subtitle: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.accentSoft))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.vertical, 4)
    }
}

private struct BuyButton: View {
    var price: Int
    var affordable: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            CoinLabel(amount: price, font: .subheadline.weight(.semibold))
                .foregroundStyle(affordable ? Theme.textPrimary : Theme.locked)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(affordable ? Theme.coinSoft : Theme.cardRaised))
        }
        .buttonStyle(.borderless)
        .disabled(!affordable)
    }
}

struct ClothingShopView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var pending: ClothingItem?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Spacer()
                        FigureView(worn: store.state.wornClothes)
                            .frame(width: 110, height: 200)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section {
                    ForEach(Catalog.clothes) { item in
                        let owned = store.state.ownedClothes.contains(item.id)
                        ShopRow(symbol: item.symbol, title: item.name,
                                subtitle: owned ? (store.isWorn(item) ? "Angezogen" : "Im Schrank") : "Arbeitskleidung") {
                            if owned {
                                Button(store.isWorn(item) ? "Ausziehen" : "Anziehen") {
                                    Haptics.tap()
                                    withAnimation { store.toggleWear(item) }
                                }
                                .buttonStyle(.borderless)
                                .font(.subheadline.weight(.semibold))
                            } else {
                                BuyButton(price: item.price, affordable: store.canAfford(item.price)) {
                                    pending = item
                                }
                            }
                        }
                    }
                } footer: {
                    Text("Gekaufte Kleidung kannst du jederzeit an- und ausziehen. Pro Körperstelle passt ein Teil, z. B. Helm oder Cap.")
                }
            }
            .navigationTitle("Kleiderschrank")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CoinLabel(amount: store.state.coins, font: .subheadline.weight(.semibold))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .alert(item: $pending) { item in
                Alert(title: Text("\(item.name) kaufen?"),
                      message: Text("Für \(item.price) Coins. Zurückgeben ist nicht möglich."),
                      primaryButton: .default(Text("Kaufen")) {
                          if store.buyClothing(item) { Haptics.result(correct: true) }
                      },
                      secondaryButton: .cancel(Text("Abbrechen")))
            }
        }
    }
}

struct ToolShopView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var pending: ToolItem?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Catalog.tools) { tool in
                        let owned = store.state.ownedTools.contains(tool.id)
                        ShopRow(symbol: tool.symbol, title: tool.name,
                                subtitle: tool.effect.title + (tool.effect.usableInExam ? " · in der Prüfung: nur Streichen" : "")) {
                            if owned {
                                Label("Im Eimer", systemImage: "checkmark.circle.fill")
                                    .labelStyle(.iconOnly)
                                    .font(.title3)
                                    .foregroundStyle(Theme.correct)
                                    .accessibilityLabel("Im Werkzeugeimer")
                            } else {
                                BuyButton(price: tool.price, affordable: store.canAfford(tool.price)) {
                                    pending = tool
                                }
                            }
                        }
                    }
                } footer: {
                    Text("Je teurer, desto stärker. In den Stufen kannst du jedes Werkzeug einmal pro Stufe einsetzen, höchstens 1 Werkzeug pro Frage. Richtig mit Werkzeug gibt \(GameStore.coinsWithJoker.signedPoints) Coins, mit gezeigter Lösung 0 Coins. In der Runde der Schande gibt es keine Werkzeuge. In der Abschlussprüfung darfst du höchstens \(GameStore.examMaxJokers) Streich-Werkzeuge einsetzen (nicht den Lecksucher) – dort wirkt nur das Streichen, danach sind sie verbraucht und müssen neu gekauft werden.")
                }
            }
            .navigationTitle("Werkzeugeimer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CoinLabel(amount: store.state.coins, font: .subheadline.weight(.semibold))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .alert(item: $pending) { tool in
                Alert(title: Text("\(tool.name) kaufen?"),
                      message: Text("Für \(tool.price) Coins. \(tool.effect.title). Zurückgeben ist nicht möglich."),
                      primaryButton: .default(Text("Kaufen")) {
                          if store.buyTool(tool) { Haptics.result(correct: true) }
                      },
                      secondaryButton: .cancel(Text("Abbrechen")))
            }
        }
    }
}
