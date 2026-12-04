import SwiftUI

/// Würth: Männchen in der Mitte, links der Kleiderschrank,
/// rechts der Werkzeugeimer.
struct WorkshopView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var sheet: Sheet?
    @State private var renaming = false
    @State private var draft = ""

    enum Sheet: String, Identifiable {
        case clothes, tools, certificates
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
                    certificateWall
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom, spacing: wide ? 40 : 8) {
                        Button { sheet = .clothes } label: {
                            VStack(spacing: 8) {
                                WardrobeShape()
                                    .frame(width: wide ? 120 : 80, height: wide ? 190 : 130)
                                Text("Kleiderschrank")
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .buttonStyle(PressableStyle())

                        VStack(spacing: 6) {
                            DancingFigure()
                                .frame(width: wide ? 200 : 170,
                                       height: min(geo.size.height * 0.56, wide ? 380 : 340))
                            NameButton { draft = store.state.playerName; renaming = true }
                            DanceToggle()
                            toolsAtFeet
                        }

                        Button { sheet = .tools } label: {
                            VStack(spacing: 8) {
                                BucketView(tools: ownedTools, total: store.state.ownedTools.count)
                                    .frame(width: wide ? 120 : 80, height: wide ? 150 : 104)
                                Text("Werkzeugeimer")
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .buttonStyle(PressableStyle())
                    }
                    .frame(maxWidth: .infinity)
                    Spacer(minLength: 0)
                    Text("Tippe auf dein Männchen, damit es tanzt, oder auf Kleiderschrank und Werkzeugeimer, um einzukaufen.")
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
            case .certificates: CertificateShopView().environmentObject(store)
            }
        }
        .alert("Name für dein Männchen", isPresented: $renaming) {
            TextField("Name", text: $draft)
                .textInputAutocapitalization(.words)
            Button("Speichern") { store.setPlayerName(draft) }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Höchstens \(GameStore.playerNameMaxLength) Zeichen.")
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

    /// Urkunden hängen eingerahmt an der Wand; Tippen öffnet die Urkunden.
    private var certificateWall: some View {
        Button { sheet = .certificates } label: {
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    ForEach(Catalog.certificates) { certificate in
                        CertificateFrame(certificate: certificate, owned: store.owns(certificate))
                            .frame(width: 58, height: 46)
                    }
                }
                Text("Urkunden")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cardRaised))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Urkunden: \(store.state.ownedCertificates.count) von \(Catalog.certificates.count)")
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

/// Eingerahmte Urkunde an der Wand (leer, solange nicht gekauft).
struct CertificateFrame: View {
    var certificate: CertificateItem
    var owned: Bool

    private static let gold = Color(red: 0.80, green: 0.62, blue: 0.24)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(owned ? Self.gold : Color.clear)
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(owned ? Color(red: 0.99, green: 0.97, blue: 0.90) : Color.clear)
                .padding(4)
            if owned {
                VStack(spacing: 2) {
                    Image(systemName: "rosette")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Self.gold)
                    Text(certificate.name)
                        .font(.system(size: 6, weight: .bold))
                        .foregroundStyle(Color(red: 0.25, green: 0.2, blue: 0.1))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal, 5)
                }
            } else {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(Theme.locked, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                Image(systemName: "plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.locked)
            }
        }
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
    var total: Int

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

                Text("\(total)")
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
    var tint: Color = Theme.accent
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(tint)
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

private struct LockedBadge: View {
    var text: String

    var body: some View {
        Label(text, systemImage: "lock.fill")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.locked)
            .lineLimit(1)
            .fixedSize()
    }
}

/// Farbmuster der Ausführung einer Stufe für die Kategorie-Überschrift.
private struct StyleSwatch: View {
    var stage: Int

    var body: some View {
        let style = OutfitStyle.forStage(stage)
        HStack(spacing: 3) {
            Circle().fill(style.main).frame(width: 10, height: 10)
            Circle().fill(style.accent).frame(width: 10, height: 10)
        }
        .overlay(Capsule().stroke(Theme.border, lineWidth: 0.5).padding(-2))
    }
}

/// Großes Männchen mit Namen oben in Kleiderschrank und Werkzeugeimer.
/// Tippen auf den Namen öffnet das Umbenennen.
struct PlayerShowcase: View {
    @EnvironmentObject private var store: GameStore
    var height: CGFloat = 300
    var showTools = false
    @State private var renaming = false
    @State private var draft = ""

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottom) {
                Ellipse()
                    .fill(Theme.border.opacity(0.6))
                    .frame(width: height * 0.42, height: height * 0.06)
                DancingFigure()
                    .frame(width: height * 0.55, height: height)
            }
            NameButton { draft = store.state.playerName; renaming = true }
            DanceToggle()
            if showTools {
                let owned = Catalog.tools.filter { store.toolCount($0) > 0 }
                if owned.isEmpty {
                    Text("Noch keine Werkzeuge im Eimer")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(owned) { tool in
                                HStack(spacing: 3) {
                                    Image(systemName: tool.symbol)
                                    Text("×\(store.toolCount(tool))").monospacedDigit()
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Theme.accentSoft))
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .alert("Name für dein Männchen", isPresented: $renaming) {
            TextField("Name", text: $draft)
                .textInputAutocapitalization(.words)
            Button("Speichern") { store.setPlayerName(draft) }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Höchstens \(GameStore.playerNameMaxLength) Zeichen.")
        }
    }
}

/// Name des Männchens mit Stift, zum Umbenennen.
struct NameButton: View {
    @EnvironmentObject private var store: GameStore
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 6) {
                Text(store.displayName)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(store.state.playerName.isEmpty ? Theme.textSecondary : Theme.textPrimary)
                    .lineLimit(1)
                Image(systemName: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Capsule().fill(Theme.card))
            .overlay(Capsule().stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Name: \(store.displayName). Tippen zum Ändern")
    }
}

/// Kachel im Shop-Raster.
private struct ShopTile<Footer: View>: View {
    var symbol: String
    var tint: Color
    var title: String
    var subtitle: String
    var highlighted = false
    var dimmed = false
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 56, height: 56)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cardRaised))
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            footer
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 190)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(highlighted ? Theme.correct : Theme.border, lineWidth: highlighted ? 2 : 1))
        .opacity(dimmed ? 0.6 : 1)
    }
}

private let shopColumns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

struct ClothingShopView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var pending: ClothingItem?
    @State private var stage = 0

    private static let styleNames = ["grün mit Streifen", "grau und hellblau", "dunkelblau mit Reflektoren", "schwarz und gold"]

    private var unlocked: Bool { store.state.allCompleted || stage <= store.state.currentStage }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    PlayerShowcase(height: 300)

                    Picker("Stufe", selection: $stage) {
                        ForEach(0..<Stages.count, id: \.self) { i in
                            Text(Stages.all[i].title).tag(i)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 8) {
                        StyleSwatch(stage: stage)
                        Text("Ausführung: \(Self.styleNames[min(stage, Self.styleNames.count - 1)])")
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        if !unlocked { LockedBadge(text: "ab \(Stages.all[stage].title)") }
                    }

                    LazyVGrid(columns: shopColumns, spacing: 12) {
                        ForEach(Catalog.clothes.filter { $0.stage == stage }) { item in
                            tile(item)
                        }
                    }

                    Text("Teile aller Stufen lassen sich frei kombinieren. Pro Körperstelle passt ein Teil, z. B. Helm oder Cap, T-Shirt oder Polo, eine Jacke. Warnweste und Stirnlampe kommen dazu.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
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
            .onAppear { stage = min(store.state.currentStage, Stages.count - 1) }
            .alert(item: $pending) { item in
                Alert(title: Text("\(item.name) (\(Stages.all[item.stage].title)) kaufen?"),
                      message: Text("Für \(item.price) Coins. Zurückgeben ist nicht möglich."),
                      primaryButton: .default(Text("Kaufen")) {
                          if store.buyClothing(item) { Haptics.result(correct: true) }
                      },
                      secondaryButton: .cancel(Text("Abbrechen")))
            }
        }
    }

    @ViewBuilder
    private func tile(_ item: ClothingItem) -> some View {
        let owned = store.state.ownedClothes.contains(item.id)
        let worn = store.isWorn(item)
        let style = OutfitStyle.forStage(item.stage)
        let tint = item.slot == .vest ? style.vest : (item.kind == "helm" ? style.helmet : style.main)
        ShopTile(symbol: item.symbol, tint: tint, title: item.name,
                 subtitle: owned ? (worn ? "Angezogen" : "Im Schrank") : Stages.all[item.stage].title,
                 highlighted: worn, dimmed: !unlocked && !owned) {
            if owned {
                Button {
                    Haptics.tap()
                    withAnimation { store.toggleWear(item) }
                } label: {
                    Text(worn ? "Ausziehen" : "Anziehen")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(worn ? Theme.cardRaised : Theme.accentSoft))
                        .foregroundStyle(worn ? Theme.textPrimary : Theme.accent)
                }
                .buttonStyle(.borderless)
            } else if unlocked {
                BuyButton(price: item.price, affordable: store.canAfford(item.price)) {
                    pending = item
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                    CoinLabel(amount: item.price, font: .subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.locked)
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
            ScrollView {
                VStack(spacing: 14) {
                    PlayerShowcase(height: 260, showTools: true)

                    LazyVGrid(columns: shopColumns, spacing: 12) {
                        ForEach(Catalog.tools) { tool in
                            let count = store.toolCount(tool)
                            ShopTile(symbol: tool.symbol, tint: Theme.accent, title: tool.name,
                                     subtitle: tool.effect.title + (tool.effect.usableInExam ? " · Prüfung: nur Streichen" : ""),
                                     highlighted: count > 0) {
                                VStack(spacing: 6) {
                                    if count > 0 {
                                        Text("Im Eimer: ×\(count)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Theme.correct)
                                            .lineLimit(1)
                                    }
                                    BuyButton(price: tool.price, affordable: store.canAfford(tool.price)) {
                                        pending = tool
                                    }
                                }
                            }
                        }
                    }

                    Text("Je teurer, desto stärker. Werkzeuge kannst du mehrfach kaufen. In den Stufen geht jede Werkzeugsorte einmal pro Stufe (ohne Verbrauch), höchstens 1 Werkzeug pro Frage. Richtig mit Werkzeug gibt \(store.coinsWithJoker.signedPoints) Coins, mit gezeigter Lösung 0 Coins. In der Runde der Schande gibt es keine Werkzeuge. In der Abschlussprüfung darfst du höchstens \(GameStore.examMaxJokers) Streich-Werkzeuge einsetzen (nicht den Lecksucher) – dort wirkt nur das Streichen, und je Einsatz wird ein Stück verbraucht.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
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

/// Ergebnis eines Urkundenkaufs: die geschenkten Werkzeuge.
private struct GiftResult: Identifiable {
    let id = UUID()
    let certificate: CertificateItem
    let tools: [ToolItem]
}

struct CertificateShopView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var pending: CertificateItem?
    @State private var gift: GiftResult?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 10) {
                        Spacer()
                        ForEach(Catalog.certificates) { certificate in
                            CertificateFrame(certificate: certificate, owned: store.owns(certificate))
                                .frame(width: 64, height: 50)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }
                Section {
                    ForEach(Catalog.certificates) { certificate in
                        let examTitle = Stages.all[certificate.stage].examTitle
                        ShopRow(symbol: "rosette", title: certificate.name,
                                subtitle: store.owns(certificate)
                                    ? "Hängt bei Würth an der Wand"
                                    : "Nach bestandener \(examTitle) · schenkt \(Catalog.certificateGiftCount) zufällige Werkzeuge",
                                tint: Color(red: 0.80, green: 0.62, blue: 0.24)) {
                            if store.owns(certificate) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(Theme.correct)
                                    .accessibilityLabel("Gekauft")
                            } else if store.isUnlocked(certificate) {
                                BuyButton(price: certificate.price, affordable: store.canAfford(certificate.price)) {
                                    pending = certificate
                                }
                            } else {
                                HStack(spacing: 6) {
                                    Image(systemName: "lock.fill")
                                    CoinLabel(amount: certificate.price, font: .subheadline.weight(.semibold))
                                }
                                .foregroundStyle(Theme.locked)
                            }
                        }
                    }
                } footer: {
                    Text("Jede Urkunde gibt es einmal. Sie wird eingerahmt bei Würth aufgehängt und schenkt dir \(Catalog.certificateGiftCount) zufällige Werkzeuge (nicht den elektronischen Lecksucher), auch solche, die du schon hast.")
                }
            }
            .navigationTitle("Urkunden")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CoinLabel(amount: store.state.coins, font: .subheadline.weight(.semibold))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .alert(item: $pending) { certificate in
                Alert(title: Text("\(certificate.name) kaufen?"),
                      message: Text("Für \(certificate.price) Coins. Du bekommst \(Catalog.certificateGiftCount) zufällige Werkzeuge geschenkt. Zurückgeben ist nicht möglich."),
                      primaryButton: .default(Text("Kaufen")) {
                          if let tools = store.buyCertificate(certificate) {
                              Haptics.result(correct: true)
                              DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                  gift = GiftResult(certificate: certificate, tools: tools)
                              }
                          }
                      },
                      secondaryButton: .cancel(Text("Abbrechen")))
            }
        }
        .alert(item: $gift) { result in
            Alert(title: Text("\(result.certificate.name) erhalten!"),
                  message: Text("Geschenkt: " + result.tools.map(\.name).joined(separator: ", ")),
                  dismissButton: .default(Text("Super")))
        }
    }
}
