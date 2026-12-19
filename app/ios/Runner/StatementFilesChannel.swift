import Flutter
import Foundation
import UIKit
import UniformTypeIdentifiers

protocol StatementFileEvents: AnyObject {
  func emit(_ method: String, _ arguments: [String: Any])
}

protocol StatementFilePresenter: AnyObject {
  func present(completion: @escaping (Result<URL?, StatementFileError>) -> Void)
}

extension StatementFileError {
  static let pickerUnavailable = StatementFileError(
    code: "unavailable", message: "Não foi possível abrir o seletor de arquivos")
  static let pickerBusy = StatementFileError(
    code: "busy", message: "Já há uma escolha de arquivo aberta")
}

private final class PendingURLs {
  private let lock = NSLock()
  private var urls: [URL] = []

  var snapshot: [URL] {
    lock.lock()
    defer { lock.unlock() }
    return urls
  }

  func add(_ added: [URL]) {
    lock.lock()
    urls.append(contentsOf: added)
    lock.unlock()
  }

  func remove(_ removed: URL) {
    lock.lock()
    if let index = urls.firstIndex(of: removed) { urls.remove(at: index) }
    lock.unlock()
  }
}

final class StatementFilesChannel {
  typealias Outcome = Result<StatementFile, StatementFileError>

  static let name = "vilanance/statement_files"
  static let shared = StatementFilesChannel(presenter: DocumentPickerPresenter())

  var events: StatementFileEvents?

  private let presenter: StatementFilePresenter
  private let reader: StatementFileReader
  private let ioQueue: DispatchQueue
  private let pending = PendingURLs()
  private var isDartReady = false
  private var waiting: [Outcome] = []
  private var inFlight = 0
  private var takeSharedReply: FlutterResult?
  private var pickReply: FlutterResult?

  init(
    presenter: StatementFilePresenter, reader: StatementFileReader = StatementFileReader(),
    ioQueue: DispatchQueue = DispatchQueue(label: "com.vilanir.vilanance.statement-files")
  ) {
    self.presenter = presenter
    self.reader = reader
    self.ioQueue = ioQueue
  }

  func attach(to messenger: FlutterBinaryMessenger) {
    forgetPreviousEngine()
    let channel = FlutterMethodChannel(name: StatementFilesChannel.name, binaryMessenger: messenger)
    events = MethodChannelEvents(channel)
    channel.setMethodCallHandler { [weak self] call, reply in
      self?.handle(call.method, reply: reply)
    }
  }

  private func forgetPreviousEngine() {
    isDartReady = false
    takeSharedReply = nil
    pickReply = nil
  }

  func handle(_ method: String, reply: @escaping FlutterResult) {
    switch method {
    case "pick": pick(reply)
    case "takeShared": takeShared(reply)
    default: reply(FlutterMethodNotImplemented)
    }
  }

  func launch(with urls: [URL]) {
    pending.add(urls)
    ioQueue.async { [reader, pending] in reader.removeLeftovers(keeping: pending.snapshot) }
    receive(urls)
  }

  func open(_ urls: [URL]) {
    pending.add(urls)
    receive(urls)
  }

  private func receive(_ urls: [URL]) {
    for url in urls {
      inFlight += 1
      read(url) { [weak self] outcome in
        self?.inFlight -= 1
        self?.deliver(outcome)
      }
    }
  }

  private func read(_ url: URL, completion: @escaping (Outcome) -> Void) {
    ioQueue.async { [reader, pending] in
      let outcome = StatementFilesChannel.outcome(of: url, with: reader)
      DispatchQueue.main.async {
        pending.remove(url)
        completion(outcome)
      }
    }
  }

  private static func outcome(of url: URL, with reader: StatementFileReader) -> Outcome {
    do {
      return .success(try reader.read(url))
    } catch let error as StatementFileError {
      return .failure(error)
    } catch {
      return .failure(.unreadable)
    }
  }

  private func deliver(_ outcome: Outcome) {
    if let reply = takeSharedReply {
      takeSharedReply = nil
      reply(StatementFilesChannel.encode(outcome))
    } else if isDartReady {
      emit(outcome)
    } else {
      waiting.append(outcome)
    }
  }

  private func emit(_ outcome: Outcome) {
    switch outcome {
    case .success(let file):
      events?.emit("shared", StatementFilesChannel.payload(file))
    case .failure(let error):
      events?.emit("sharedError", ["code": error.code, "message": error.message])
    }
  }

  private func takeShared(_ reply: @escaping FlutterResult) {
    guard takeSharedReply == nil else { return reply(nil) }
    isDartReady = true
    if !waiting.isEmpty {
      let rest = Array(waiting.dropFirst())
      reply(StatementFilesChannel.encode(waiting[0]))
      waiting.removeAll()
      rest.forEach(emit)
    } else if inFlight > 0 {
      takeSharedReply = reply
    } else {
      reply(nil)
    }
  }

  private func pick(_ reply: @escaping FlutterResult) {
    guard pickReply == nil else {
      return reply(StatementFilesChannel.encode(.failure(.pickerBusy)))
    }
    pickReply = reply
    presenter.present { [weak self] picked in self?.picked(picked) }
  }

  private func picked(_ picked: Result<URL?, StatementFileError>) {
    switch picked {
    case .success(nil):
      finishPick(nil)
    case .success(let url?):
      pending.add([url])
      read(url) { [weak self] outcome in self?.finishPick(StatementFilesChannel.encode(outcome)) }
    case .failure(let error):
      finishPick(StatementFilesChannel.encode(.failure(error)))
    }
  }

  private func finishPick(_ answer: Any?) {
    guard let reply = pickReply else { return }
    pickReply = nil
    reply(answer)
  }

  private static func payload(_ file: StatementFile) -> [String: Any] {
    ["name": file.name, "bytes": FlutterStandardTypedData(bytes: file.bytes)]
  }

  private static func encode(_ outcome: Outcome) -> Any {
    switch outcome {
    case .success(let file): return payload(file)
    case .failure(let error): return FlutterError(code: error.code, message: error.message, details: nil)
    }
  }
}

private final class MethodChannelEvents: StatementFileEvents {
  private let channel: FlutterMethodChannel

  init(_ channel: FlutterMethodChannel) { self.channel = channel }

  func emit(_ method: String, _ arguments: [String: Any]) {
    channel.invokeMethod(method, arguments: arguments)
  }
}

final class DocumentPickerPresenter: NSObject, StatementFilePresenter, UIDocumentPickerDelegate,
  UIAdaptivePresentationControllerDelegate
{
  static let ofxTypeIdentifier = "com.vilanir.vilanance.ofx"

  private var completion: ((Result<URL?, StatementFileError>) -> Void)?

  func present(completion: @escaping (Result<URL?, StatementFileError>) -> Void) {
    guard let top = DocumentPickerPresenter.topViewController() else {
      return completion(.failure(.pickerUnavailable))
    }
    let types = [
      UTType.commaSeparatedText, UTType(DocumentPickerPresenter.ofxTypeIdentifier), .plainText,
    ].compactMap { $0 }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
    picker.allowsMultipleSelection = false
    picker.delegate = self
    picker.presentationController?.delegate = self
    self.completion = completion
    top.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(.success(urls.first))
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(.success(nil))
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    finish(.success(nil))
  }

  private func finish(_ result: Result<URL?, StatementFileError>) {
    let pending = completion
    completion = nil
    pending?(result)
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}
