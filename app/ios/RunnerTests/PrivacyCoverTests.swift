import Testing
import UIKit

@testable import Runner

@MainActor
struct PrivacyCoverTests {

  private func hostScene() throws -> UIWindowScene {
    try #require(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
  }

  private func keyWindow(of scene: UIWindowScene) -> UIWindow? {
    scene.windows.first(where: \.isKeyWindow)
  }

  private func rgba(_ color: UIColor?, _ style: UIUserInterfaceStyle) throws -> [CGFloat] {
    let resolved = try #require(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    return [red, green, blue, alpha].map { ($0 * 255).rounded() / 255 }
  }

  private func hex(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> [CGFloat] {
    [red / 255, green / 255, blue / 255, 1].map { ($0 * 255).rounded() / 255 }
  }

  private func covered() throws -> (PrivacyCover, UIWindowScene) {
    let scene = try hostScene()
    let cover = PrivacyCover()
    cover.show(in: scene)
    return (cover, scene)
  }

  @Test("R13.3 shows an own visible window in the scene when focus is lost")
  func showsWhenFocusIsLost() throws {
    let (cover, scene) = try covered()
    defer { cover.hide() }

    let window = try #require(cover.window)
    #expect(!window.isHidden)
    #expect(window.windowScene === scene)
    #expect(scene.windows.contains(window))
  }

  @Test("R13.3 disappears when the app is active again")
  func disappearsWhenActiveAgain() throws {
    let (cover, scene) = try covered()
    let window = try #require(cover.window)

    cover.hide()

    #expect(cover.window == nil)
    #expect(window.isHidden)
    #expect(!scene.windows.contains(where: { !$0.isHidden && $0 === window }))
  }

  @Test("R13.3 two focus losses in a row keep a single window")
  func doesNotDuplicate() throws {
    let (cover, scene) = try covered()
    defer { cover.hide() }
    let first = try #require(cover.window)

    cover.show(in: scene)

    #expect(cover.window === first)
    #expect(scene.windows.filter { $0.windowLevel == PrivacyCover.level }.count == 1)
  }

  @Test("R13.3 closes the keyboard, which the system draws above every window")
  func closesTheKeyboard() throws {
    let scene = try hostScene()
    let field = UITextField()
    try #require(keyWindow(of: scene)).addSubview(field)
    defer { field.removeFromSuperview() }
    try #require(field.becomeFirstResponder())
    let cover = PrivacyCover()
    defer { cover.hide() }

    cover.show(in: scene)

    #expect(!field.isFirstResponder)
  }

  @Test("R13.3 hiding without showing does nothing")
  func hideWithoutShowIsHarmless() {
    let cover = PrivacyCover()

    cover.hide()

    #expect(cover.window == nil)
  }

  @Test("R13.3 shows again after a full cycle")
  func showsAgainAfterCycle() throws {
    let (cover, scene) = try covered()
    cover.hide()

    cover.show(in: scene)
    defer { cover.hide() }

    #expect(cover.window?.isHidden == false)
  }

  @Test("R13.3 is never the key window and leaves the app's key window alone")
  func neverKeyWindow() throws {
    let scene = try hostScene()
    let before = try #require(keyWindow(of: scene))
    let cover = PrivacyCover()

    cover.show(in: scene)
    let during = try #require(cover.window)
    #expect(!during.isKeyWindow)
    #expect(keyWindow(of: scene) === before)

    cover.hide()
    #expect(keyWindow(of: scene) === before)
  }

  @Test("R13.3 uses the page color in light and dark")
  func usesPageColor() throws {
    let (cover, _) = try covered()
    defer { cover.hide() }
    let background = try #require(cover.window?.backgroundColor)

    #expect(try rgba(background, .dark) == hex(0x0E, 0x0F, 0x11))
    #expect(try rgba(background, .light) == hex(0xF9, 0xFA, 0xFC))
  }

  @Test("R13.3 shows the app name in a color that reads on both backgrounds")
  func namesTheAppWithContrast() throws {
    let (cover, _) = try covered()
    defer { cover.hide() }
    let root = try #require(cover.window?.rootViewController?.view)
    let label = try #require(root.subviews.compactMap { $0 as? UILabel }.first)

    #expect(label.text == "Vilanance")
    #expect(try rgba(label.textColor, .dark) == hex(0xED, 0xEE, 0xF1))
    #expect(try rgba(label.textColor, .light) == hex(0x13, 0x16, 0x1B))
  }

  @Test("R13.3 is opaque and sits above alerts")
  func opaqueAndAboveAlerts() throws {
    let (cover, _) = try covered()
    defer { cover.hide() }
    let window = try #require(cover.window)

    #expect(try rgba(window.backgroundColor, .dark)[3] == 1)
    #expect(try rgba(window.backgroundColor, .light)[3] == 1)
    #expect(window.windowLevel > .alert)
  }

  @Test("R13.3 the scene delegate covers on losing focus and uncovers on regaining it")
  func sceneDelegateDrivesTheCover() throws {
    let scene = try hostScene()
    let delegate = SceneDelegate()

    delegate.sceneWillResignActive(scene)
    #expect(delegate.cover.window?.isHidden == false)

    delegate.sceneDidBecomeActive(scene)
    #expect(delegate.cover.window == nil)
  }
}
