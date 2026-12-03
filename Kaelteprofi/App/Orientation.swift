import UIKit

/// Ausrichtung je nach Display des faltbaren iPhones:
/// - Innendisplay (aufgeklappt, breit): hoch und quer
/// - Außendisplay (zugeklappt, schmal): nur hochkant
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        OrientationPolicy.mask(for: window)
    }
}

enum OrientationPolicy {
    /// Ab dieser kürzeren Bildschirmkante (in Punkten) gilt das Display als Innendisplay.
    /// Das breiteste klassische iPhone hat hochkant ca. 440 pt.
    static let wideDisplayMinShortSide: CGFloat = 520

    static func isWideDisplay(_ screen: UIScreen?) -> Bool {
        guard let bounds = screen?.bounds else { return false }
        return min(bounds.width, bounds.height) >= wideDisplayMinShortSide
    }

    static func mask(for window: UIWindow?) -> UIInterfaceOrientationMask {
        let screen = window?.windowScene?.screen ?? activeScene?.screen
        return isWideDisplay(screen) ? .allButUpsideDown : .portrait
    }

    private static var activeScene: UIWindowScene? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    }

    /// Nach dem Auf- oder Zuklappen die erlaubten Ausrichtungen neu abfragen lassen.
    static func refresh() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            }
        }
    }
}
