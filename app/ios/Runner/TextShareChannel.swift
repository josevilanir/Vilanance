import Flutter
import UIKit

struct TextShareError: Error, Equatable {
  let code: String
  let message: String

  static let unavailable = TextShareError(
    code: "unavailable", message: "Não foi possível abrir o compartilhar")
  static let busy = TextShareError(code: "busy", message: "O compartilhar já está aberto")
}

protocol TextPresenter: AnyObject {
  func present(_ text: String, completion: @escaping (TextShareError?) -> Void)
  func dismiss()
}

final class TextShareChannel {
  static let name = "vilanance/text_share"
  static let shared = TextShareChannel(presenter: ActivityPresenter())

  private let presenter: TextPresenter

  init(presenter: TextPresenter) { self.presenter = presenter }

  func attach(to messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: TextShareChannel.name, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, reply in
      self?.handle(call.method, arguments: call.arguments, reply: reply)
    }
  }

  func dismiss() { presenter.dismiss() }

  func handle(_ method: String, arguments: Any?, reply: @escaping FlutterResult) {
    guard method == "share" else { return reply(FlutterMethodNotImplemented) }
    let text = (arguments as? [String: Any])?["text"] as? String ?? ""
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      return reply(TextShareChannel.encode(.unavailable))
    }
    presenter.present(text) { error in reply(error.map(TextShareChannel.encode)) }
  }

  private static func encode(_ error: TextShareError) -> FlutterError {
    FlutterError(code: error.code, message: error.message, details: nil)
  }
}

final class ActivityPresenter: TextPresenter {
  private let topViewController: () -> UIViewController?
  private weak var current: UIActivityViewController?

  init(
    topViewController: @escaping () -> UIViewController? = DocumentPickerPresenter.topViewController
  ) {
    self.topViewController = topViewController
  }

  func present(_ text: String, completion: @escaping (TextShareError?) -> Void) {
    guard current?.presentingViewController == nil else { return completion(.busy) }
    guard let top = topViewController() else {
      return completion(.unavailable)
    }
    let sheet = ActivityPresenter.sheet(for: text, over: top.view)
    current = sheet
    top.present(sheet, animated: true)
    completion(sheet.presentingViewController == nil ? .unavailable : nil)
  }

  func dismiss() {
    current?.presentingViewController?.dismiss(animated: false)
  }

  static func sheet(for text: String, over view: UIView) -> UIActivityViewController {
    let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
    if let popover = sheet.popoverPresentationController {
      popover.sourceView = view
      popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.maxY, width: 0, height: 0)
      popover.permittedArrowDirections = []
    }
    return sheet
  }
}
