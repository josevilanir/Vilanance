import UIKit

final class PrivacyCover {
  static let level = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue + 1)
  static let title = "Vilanance"

  static let background = dynamic(dark: 0x0E0F11, light: 0xF9FAFC)
  static let foreground = dynamic(dark: 0xEDEEF1, light: 0x13161B)

  private(set) var window: UIWindow?

  func show(in scene: UIWindowScene) {
    guard window == nil else { return }
    UIView.performWithoutAnimation { scene.windows.forEach { $0.endEditing(true) } }
    let cover = UIWindow(windowScene: scene)
    cover.windowLevel = PrivacyCover.level
    cover.backgroundColor = PrivacyCover.background
    cover.rootViewController = CoverViewController()
    cover.isHidden = false
    window = cover
  }

  func hide() {
    window?.isHidden = true
    window = nil
  }

  private static func dynamic(dark: UInt32, light: UInt32) -> UIColor {
    UIColor { traits in color(traits.userInterfaceStyle == .dark ? dark : light) }
  }

  private static func color(_ rgb: UInt32) -> UIColor {
    UIColor(
      red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255,
      blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
  }
}

private final class CoverViewController: UIViewController {
  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = PrivacyCover.background
    let label = UILabel()
    label.text = PrivacyCover.title
    label.textColor = PrivacyCover.foreground
    label.font = .systemFont(ofSize: 28, weight: .semibold)
    label.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(label)
    NSLayoutConstraint.activate([
      label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
    ])
  }
}
