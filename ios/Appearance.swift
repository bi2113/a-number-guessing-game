import UIKit

/// 0 = follow the phone, 1 = light, 2 = dark.
/// Set on the window itself, so the whole app (including sheets) switches reliably.
func applyAppearance(_ choice: Int) {
    let style: UIUserInterfaceStyle = choice == 1 ? .light : (choice == 2 ? .dark : .unspecified)
    DispatchQueue.main.async {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows { window.overrideUserInterfaceStyle = style }
        }
    }
}
