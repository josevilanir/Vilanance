import Flutter
import Foundation
import Testing

@testable import Runner

private final class Journal {
  var entries: [String] = []
}

private final class FakeEvents: StatementFileEvents {
  let journal: Journal
  init(_ journal: Journal) { self.journal = journal }

  func emit(_ method: String, _ arguments: [String: Any]) {
    journal.entries.append("event:\(method):\(describe(arguments))")
  }
}

private final class FakeMessenger: NSObject, FlutterBinaryMessenger {
  func send(onChannel channel: String, message: Data?) {}
  func send(
    onChannel channel: String, message: Data?, binaryReply callback: FlutterBinaryReply?
  ) {}
  func setMessageHandlerOnChannel(
    _ channel: String, binaryMessageHandler handler: FlutterBinaryMessageHandler?
  ) -> FlutterBinaryMessengerConnection { 0 }
  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}

private final class FakePresenter: StatementFilePresenter {
  var completions: [(Result<URL?, StatementFileError>) -> Void] = []

  func present(completion: @escaping (Result<URL?, StatementFileError>) -> Void) {
    completions.append(completion)
  }

  func complete(_ result: Result<URL?, StatementFileError>) {
    completions.removeFirst()(result)
  }
}

private func describe(_ value: Any?) -> String {
  switch value {
  case nil: return "nil"
  case let error as FlutterError: return "error:\(error.code):\(error.message ?? "")"
  case let map as [String: Any]:
    if let bytes = map["bytes"] as? FlutterStandardTypedData {
      return "file:\(map["name"] ?? "?")=\(String(decoding: bytes.data, as: UTF8.self))"
    }
    return "map:\(map["code"] ?? "?")"
  default: return "other"
  }
}

private final class Harness {
  let root: URL
  let inbox: URL
  let queue = DispatchQueue(label: "t05.tests.io")
  let journal = Journal()
  let presenter = FakePresenter()
  let channel: StatementFilesChannel

  init() throws {
    root = FileManager.default.temporaryDirectory
      .appendingPathComponent("vilanance-t05-channel-\(UUID().uuidString)", isDirectory: true)
    inbox = root.appendingPathComponent("Documents/Inbox", isDirectory: true)
    let temporary = root.appendingPathComponent("tmp", isDirectory: true)
    for directory in [inbox, temporary] {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }
    channel = StatementFilesChannel(
      presenter: presenter,
      reader: StatementFileReader(inbox: inbox, temporary: temporary),
      ioQueue: queue)
    channel.events = FakeEvents(journal)
  }

  deinit { try? FileManager.default.removeItem(at: root) }

  var entries: [String] { journal.entries }

  func file(_ name: String) throws -> URL {
    let url = inbox.appendingPathComponent(name)
    try Data("conteudo-\(name)".utf8).write(to: url)
    return url
  }

  func missing(_ name: String) -> URL { inbox.appendingPathComponent(name) }

  func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

  func call(_ method: String, as tag: String) {
    channel.handle(method) { [journal] value in
      journal.entries.append("\(tag):\(describe(value))")
    }
  }

  func attachNewEngine() {
    channel.attach(to: FakeMessenger())
    channel.events = FakeEvents(journal)
  }

  func hold() -> DispatchSemaphore {
    let gate = DispatchSemaphore(value: 0)
    queue.async { gate.wait() }
    return gate
  }

  func drain() async {
    await withCheckedContinuation { continuation in
      queue.async { DispatchQueue.main.async { continuation.resume() } }
    }
  }

  func settle(until condition: () -> Bool) async {
    for _ in 0..<500 where !condition() { try? await Task.sleep(nanoseconds: 10_000_000) }
  }
}

@MainActor
struct StatementFilesChannelTests {

  @Test("T05 hands the file that arrived before Dart out once, through takeShared")
  func fileBeforeDartLeavesOnce() async throws {
    let h = try Harness()
    h.channel.launch(with: [try h.file("a.csv")])
    await h.drain()

    h.call("takeShared", as: "first")
    h.call("takeShared", as: "second")

    #expect(h.entries == ["first:file:a.csv=conteudo-a.csv", "second:nil"])
  }

  @Test("T05 answers takeShared with null when nothing arrived")
  func nothingArrivedAnswersNull() throws {
    let h = try Harness()

    h.call("takeShared", as: "take")

    #expect(h.entries == ["take:nil"])
  }

  @Test("T05 emits shared for a file that arrives once Dart is ready")
  func fileAfterDartIsEmitted() async throws {
    let h = try Harness()
    h.call("takeShared", as: "take")

    h.channel.open([try h.file("a.ofx")])
    await h.settle { h.entries.count == 2 }

    #expect(h.entries == ["take:nil", "event:shared:file:a.ofx=conteudo-a.ofx"])
  }

  @Test("T05 emits sharedError when a file fails once Dart is ready")
  func failureAfterDartIsEmitted() async throws {
    let h = try Harness()
    h.call("takeShared", as: "take")

    h.channel.open([h.missing("ausente.csv")])
    await h.settle { h.entries.count == 2 }

    #expect(h.entries == ["take:nil", "event:sharedError:map:unreadable"])
  }

  @Test("T05 answers takeShared with the error of a file that failed before Dart")
  func failureBeforeDartAnswersTakeShared() async throws {
    let h = try Harness()
    h.channel.launch(with: [h.missing("ausente.csv")])
    await h.drain()

    h.call("takeShared", as: "take")

    #expect(h.entries == ["take:error:unreadable:Não foi possível ler o arquivo"])
  }

  @Test("T05 delivers two files that arrived together: the first by return, the second by shared")
  func twoFilesBeforeDartBothArrive() async throws {
    let h = try Harness()
    h.channel.launch(with: [try h.file("a.csv"), try h.file("b.csv")])
    await h.drain()

    h.call("takeShared", as: "take")

    #expect(
      h.entries == ["take:file:a.csv=conteudo-a.csv", "event:shared:file:b.csv=conteudo-b.csv"])
  }

  @Test("T05 emits both files that arrive together once Dart is ready")
  func twoFilesAfterDartBothArrive() async throws {
    let h = try Harness()
    h.call("takeShared", as: "take")

    h.channel.open([try h.file("a.csv"), try h.file("b.csv")])
    await h.settle { h.entries.count == 3 }

    #expect(
      h.entries == [
        "take:nil", "event:shared:file:a.csv=conteudo-a.csv",
        "event:shared:file:b.csv=conteudo-b.csv",
      ])
  }

  @Test("T05 keeps takeShared waiting for a read still running instead of answering null")
  func takeSharedWaitsForReadInProgress() async throws {
    let h = try Harness()
    let gate = h.hold()
    h.channel.launch(with: [try h.file("a.csv"), try h.file("b.csv")])

    h.call("takeShared", as: "take")
    #expect(h.entries.isEmpty)
    gate.signal()
    await h.settle { h.entries.count == 2 }

    #expect(
      h.entries == ["take:file:a.csv=conteudo-a.csv", "event:shared:file:b.csv=conteudo-b.csv"])
  }

  @Test("T05 refuses a second pick with busy while the first is open")
  func secondPickIsBusy() throws {
    let h = try Harness()

    h.call("pick", as: "first")
    h.call("pick", as: "second")

    #expect(h.entries == ["second:error:busy:Já há uma escolha de arquivo aberta"])
    #expect(h.presenter.completions.count == 1)
  }

  @Test("T05 answers null when the picker is cancelled and frees the next pick")
  func cancelledPickAnswersNull() throws {
    let h = try Harness()
    h.call("pick", as: "first")

    h.presenter.complete(.success(nil))
    h.call("pick", as: "second")

    #expect(h.entries == ["first:nil"])
    #expect(h.presenter.completions.count == 1)
  }

  @Test("T05 answers an error when there is nothing to present the picker on")
  func pickWithoutPresenterAnswersError() throws {
    let h = try Harness()
    h.call("pick", as: "pick")

    h.presenter.complete(.failure(.pickerUnavailable))
    h.call("pick", as: "again")

    #expect(h.entries == ["pick:error:unavailable:Não foi possível abrir o seletor de arquivos"])
    #expect(h.presenter.completions.count == 1)
  }

  @Test("T05 answers the picked file with name and bytes and deletes its copy")
  func pickedFileIsAnswered() async throws {
    let h = try Harness()
    let url = try h.file("a.csv")
    h.call("pick", as: "pick")

    h.presenter.complete(.success(url))
    await h.settle { !h.entries.isEmpty }

    #expect(h.entries == ["pick:file:a.csv=conteudo-a.csv"])
    #expect(!h.exists(url))
    h.call("pick", as: "again")
    #expect(h.presenter.completions.count == 1)
  }

  @Test("T05 answers the read error of a picked file and frees the next pick")
  func pickedFileFailureFreesNextPick() async throws {
    let h = try Harness()
    h.call("pick", as: "pick")

    h.presenter.complete(.success(h.missing("ausente.csv")))
    await h.settle { !h.entries.isEmpty }
    h.call("pick", as: "again")

    #expect(h.entries == ["pick:error:unreadable:Não foi possível ler o arquivo"])
    #expect(h.presenter.completions.count == 1)
  }

  @Test("T05 launch cleanup removes leftovers and keeps the file that opened the app")
  func launchCleanupKeepsLaunchFile() async throws {
    let h = try Harness()
    let stale = try h.file("velho.csv")
    h.channel.launch(with: [try h.file("a.csv")])
    await h.drain()

    h.call("takeShared", as: "take")

    #expect(h.entries == ["take:file:a.csv=conteudo-a.csv"])
    #expect(!h.exists(stale))
  }

  @Test("T05 launch cleanup never deletes a file that opens right after, before it is read")
  func launchCleanupSparesLaterOpening() async throws {
    let h = try Harness()
    let gate = h.hold()
    h.channel.launch(with: [try h.file("a.csv")])
    h.channel.open([try h.file("b.csv")])
    gate.signal()
    await h.drain()

    h.call("takeShared", as: "take")

    #expect(
      h.entries == ["take:file:a.csv=conteudo-a.csv", "event:shared:file:b.csv=conteudo-b.csv"])
  }

  @Test("T05 holds files again for a new engine until its Dart side asks for them")
  func newEngineWaitsForItsOwnDart() async throws {
    let h = try Harness()
    h.call("takeShared", as: "old")

    h.attachNewEngine()
    h.channel.open([try h.file("a.csv")])
    await h.drain()
    h.call("takeShared", as: "new")

    #expect(h.entries == ["old:nil", "new:file:a.csv=conteudo-a.csv"])
  }

  @Test("T05 a pick left open by the previous engine does not block the new one")
  func newEngineCanPick() throws {
    let h = try Harness()
    h.call("pick", as: "old")

    h.attachNewEngine()
    h.call("pick", as: "new")

    #expect(h.entries.isEmpty)
    #expect(h.presenter.completions.count == 2)
  }

  @Test("T05 answers notImplemented for an unknown method")
  func unknownMethodIsNotImplemented() throws {
    let h = try Harness()
    var answer: Any?

    h.channel.handle("outro") { answer = $0 }

    #expect((answer as? NSObject) === FlutterMethodNotImplemented)
  }
}
