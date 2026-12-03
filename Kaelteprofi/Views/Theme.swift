import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Color {
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

/// Farben der App. Der Dunkelmodus nutzt bewusst dunkles Grau statt Schwarz.
enum Theme {
    static let background    = Color.dynamic(light: 0xEEF2F7, dark: 0x26282C)
    static let card          = Color.dynamic(light: 0xFFFFFF, dark: 0x32353A)
    static let cardRaised    = Color.dynamic(light: 0xF6F8FB, dark: 0x3B3E44)
    static let border        = Color.dynamic(light: 0xD9E0E8, dark: 0x464A51)
    static let textPrimary   = Color.dynamic(light: 0x15202B, dark: 0xF1F3F5)
    static let textSecondary = Color.dynamic(light: 0x5A6776, dark: 0xA8AFB9)
    static let accent        = Color.dynamic(light: 0x1673D1, dark: 0x5AAEFF)
    static let accentSoft    = Color.dynamic(light: 0xDCEBFB, dark: 0x2D4157)
    static let correct       = Color.dynamic(light: 0x1E9E57, dark: 0x2FBF71)
    static let correctSoft   = Color.dynamic(light: 0xDDF4E6, dark: 0x27443A)
    static let wrong         = Color.dynamic(light: 0xD7373F, dark: 0xF0545B)
    static let wrongSoft     = Color.dynamic(light: 0xFBE1E2, dark: 0x4D2E31)
    static let shame         = Color.dynamic(light: 0xB8323A, dark: 0xF06A70)
    static let locked        = Color.dynamic(light: 0x9AA5B1, dark: 0x6E757E)

    static let corner: CGFloat = 18
}

struct CardBackground: ViewModifier {
    var fill: Color = Theme.card
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

extension View {
    func card(_ fill: Color = Theme.card) -> some View {
        modifier(CardBackground(fill: fill))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.accent
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(color)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.accentSoft)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

enum Haptics {
    static func result(correct: Bool) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(correct ? .success : .error)
    }

    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

extension Int {
    /// Punkte mit Vorzeichen, z. B. „+10“ oder „−5“.
    var signedPoints: String {
        self > 0 ? "+\(self)" : (self < 0 ? "−\(-self)" : "0")
    }
}

extension Theme {
    static let coin     = Color.dynamic(light: 0xC98A06, dark: 0xF5C042)
    static let coinSoft = Color.dynamic(light: 0xFBF0D2, dark: 0x4A3F22)
    static let exam     = Color.dynamic(light: 0x6D4BD1, dark: 0xA68BFF)
    static let examSoft = Color.dynamic(light: 0xEAE4FB, dark: 0x3A3355)
}

/// Coin-Symbol mit Betrag.
struct CoinLabel: View {
    var amount: Int
    var font: Font = .headline
    var signed = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "c.circle.fill")
                .foregroundStyle(Theme.coin)
            Text(signed ? amount.signedPoints : "\(amount)")
                .monospacedDigit()
                .lineLimit(1)
        }
        .font(font)
        .fixedSize()
    }
}
