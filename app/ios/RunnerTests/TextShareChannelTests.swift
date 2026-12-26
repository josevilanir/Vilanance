import Flutter
import Testing

@testable import Runner

private final class FakeTextPresenter: TextPresenter {
  var texts: [String] = []
  var error: TextShareError?
  var dismissals = 0

  func present(_ text: String, completion: @escaping (TextShareError?) -> Void) {
    texts.append(text)
    completion(error)
  }

  func dismiss() { dismissals += 1 }
}

@MainActor
struct TextShareChannelTests {
  private func share(_ arguments: Any?, with presenter: FakeTextPresenter) -> [Any?] {
    var replies: [Any?] = []
    TextShareChannel(presenter: presenter).handle("share", arguments: arguments) {
      replies.append($0)
    }
    return replies
  }

  @Test("R19.9 presents exactly the text it received and answers null once")
  func presentsTheText() {
    let presenter = FakeTextPresenter()

    let replies = share(["text": "Ana, até este mês ficou R$ 40,00"], with: presenter)

    #expect(presenter.texts == ["Ana, até este mês ficou R$ 40,00"])
    #expect(replies.count == 1)
    #expect(replies[0] == nil)
  }

  @Test("R19.9 answers the presenter's error", arguments: [TextShareError.busy, .unavailable])
  func answersTheError(error: TextShareError) {
    let presenter = FakeTextPresenter()
    presenter.error = error

    let replies = share(["text": "x"], with: presenter)

    #expect(replies.count == 1)
    #expect((replies[0] as? FlutterError)?.code == error.code)
  }

  @Test("R19.9 refuses a missing or blank text without presenting")
  func refusesBlankText() {
    for arguments in [nil, [:], ["text": " \n"], ["text": 7]] as [[String: Any]?] {
      let presenter = FakeTextPresenter()

      let replies = share(arguments, with: presenter)

      #expect(presenter.texts.isEmpty)
      #expect((replies.first as? FlutterError)?.code == "unavailable")
    }
  }

  @Test("R13.2 dismissing reaches the open sheet")
  func dismissReachesThePresenter() {
    let presenter = FakeTextPresenter()

    TextShareChannel(presenter: presenter).dismiss()

    #expect(presenter.dismissals == 1)
  }

  @Test("R19.9 answers unavailable once when there is nothing to present on")
  func presenterWithoutAScreenAnswers() {
    var answers: [TextShareError?] = []

    ActivityPresenter(topViewController: { nil }).present("x") { answers.append($0) }

    #expect(answers == [.unavailable])
  }

  @Test("R19.9 answers notImplemented for an unknown method")
  func unknownMethodIsNotImplemented() {
    var answer: Any?

    TextShareChannel(presenter: FakeTextPresenter()).handle("outro", arguments: nil) { answer = $0 }

    #expect((answer as? NSObject) === FlutterMethodNotImplemented)
  }
}
