import Foundation
import Testing

@testable import Runner

struct StatementFileReaderTests {

  private struct Sandbox {
    let root: URL
    let inbox: URL
    let temporary: URL
    let outside: URL
    let reader: StatementFileReader
  }

  private func makeSandbox() throws -> Sandbox {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent("vilanance-t05-\(UUID().uuidString)", isDirectory: true)
    let inbox = root.appendingPathComponent("Documents/Inbox", isDirectory: true)
    let temporary = root.appendingPathComponent("tmp", isDirectory: true)
    let outside = root.appendingPathComponent("Documents/Inbox2", isDirectory: true)
    for directory in [inbox, temporary, outside] {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }
    let reader = StatementFileReader(inbox: inbox, temporary: temporary)
    return Sandbox(root: root, inbox: inbox, temporary: temporary, outside: outside, reader: reader)
  }

  private func remove(_ sandbox: Sandbox) {
    try? FileManager.default.setAttributes(
      [.posixPermissions: 0o755], ofItemAtPath: sandbox.inbox.path)
    try? FileManager.default.removeItem(at: sandbox.root)
  }

  private func write(_ bytes: Data, to url: URL) throws -> URL {
    try bytes.write(to: url)
    return url
  }

  private func exists(_ url: URL) -> Bool {
    (try? url.checkResourceIsReachable()) ?? false
  }

  @Test("T05 reads the file name and its bytes")
  func readsNameAndBytes() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let payload = Data("data;valor\n01/01/2026;-10,00\n".utf8)
    let file = try write(payload, to: sandbox.outside.appendingPathComponent("extrato.csv"))

    let result = try sandbox.reader.read(file)

    #expect(result.name == "extrato.csv")
    #expect(result.bytes == payload)
  }

  @Test("T05 accepts a file of exactly 5 MB")
  func acceptsExactlyFiveMegabytes() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let payload = Data(repeating: 0x41, count: 5 * 1024 * 1024)
    let file = try write(payload, to: sandbox.outside.appendingPathComponent("limite.csv"))

    let result = try sandbox.reader.read(file)

    #expect(result.bytes.count == 5 * 1024 * 1024)
  }

  @Test("T05 refuses a file of 5 MB plus one byte as too_large")
  func refusesOneByteOverTheLimit() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let payload = Data(repeating: 0x41, count: 5 * 1024 * 1024 + 1)
    let file = try write(payload, to: sandbox.outside.appendingPathComponent("grande.csv"))

    let error = #expect(throws: StatementFileError.self) {
      try sandbox.reader.read(file)
    }

    #expect(error?.code == "too_large")
    #expect(error?.message == "Arquivo maior que 5 MB")
  }

  @Test("T05 reports a missing file as unreadable without exposing its path")
  func missingFileIsUnreadable() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let missing = sandbox.outside.appendingPathComponent("ausente.csv")

    let error = #expect(throws: StatementFileError.self) {
      try sandbox.reader.read(missing)
    }

    #expect(error?.code == "unreadable")
    #expect(error?.message.contains("ausente") == false)
    #expect(error?.message.contains(sandbox.root.lastPathComponent) == false)
  }

  @Test("T05 deletes the copy in Documents/Inbox after reading it")
  func deletesInboxCopyAfterReading() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let file = try write(Data("a".utf8), to: sandbox.inbox.appendingPathComponent("a.csv"))

    _ = try sandbox.reader.read(file)

    #expect(!exists(file))
  }

  @Test("T05 deletes the copy in the temporary folder after reading it")
  func deletesTemporaryCopyAfterReading() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let file = try write(Data("a".utf8), to: sandbox.temporary.appendingPathComponent("a.ofx"))

    _ = try sandbox.reader.read(file)

    #expect(!exists(file))
  }

  @Test("T05 deletes the copy even when it is over the limit")
  func deletesCopyWhenTooLarge() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let big = Data(repeating: 0x41, count: 5 * 1024 * 1024 + 1)
    let file = try write(big, to: sandbox.inbox.appendingPathComponent("grande.csv"))

    #expect(throws: StatementFileError.self) { try sandbox.reader.read(file) }

    #expect(!exists(file))
  }

  @Test("T05 deletes the copy even when reading it fails")
  func deletesCopyWhenReadFails() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let file = try write(Data("a".utf8), to: sandbox.temporary.appendingPathComponent("a.csv"))
    try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file.path)

    let error = #expect(throws: StatementFileError.self) { try sandbox.reader.read(file) }

    #expect(error?.code == "unreadable")
    #expect(!exists(file))
  }

  @Test("T05 never deletes a file outside the copy folders")
  func keepsFileOutsideCopyFolders() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let sibling = try write(Data("a".utf8), to: sandbox.outside.appendingPathComponent("a.csv"))
    let elsewhere = try write(Data("b".utf8), to: sandbox.root.appendingPathComponent("b.csv"))

    _ = try sandbox.reader.read(sibling)
    _ = try sandbox.reader.read(elsewhere)

    #expect(exists(sibling))
    #expect(exists(elsewhere))
  }

  @Test("T05 never deletes a file reached through .. out of the Inbox")
  func keepsFileReachedThroughParentReference() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let target = try write(Data("a".utf8), to: sandbox.outside.appendingPathComponent("a.csv"))
    let sneaky = URL(
      fileURLWithPath: sandbox.inbox.path + "/../Inbox2/a.csv")

    let result = try sandbox.reader.read(sneaky)

    #expect(result.bytes == Data("a".utf8))
    #expect(exists(target))
  }

  @Test("T05 never deletes a file reached through a symbolic link out of the Inbox")
  func keepsTargetOfSymbolicLink() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let target = try write(Data("a".utf8), to: sandbox.outside.appendingPathComponent("a.csv"))
    let link = sandbox.inbox.appendingPathComponent("atalho", isDirectory: true)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: sandbox.outside)

    let result = try sandbox.reader.read(link.appendingPathComponent("a.csv"))

    #expect(result.bytes == Data("a".utf8))
    #expect(exists(target))
  }

  @Test("T05 deletes the copy when the Inbox is reached through a symbolic link")
  func deletesCopyReachedThroughAliasOfInbox() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let file = try write(Data("a".utf8), to: sandbox.inbox.appendingPathComponent("a.csv"))
    let alias = sandbox.root.appendingPathComponent("alias", isDirectory: true)
    try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: sandbox.inbox)

    _ = try sandbox.reader.read(alias.appendingPathComponent("a.csv"))

    #expect(!exists(file))
  }

  @Test("T05 still returns the bytes when the copy cannot be deleted")
  func returnsBytesWhenDeleteFails() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let file = try write(Data("a".utf8), to: sandbox.inbox.appendingPathComponent("a.csv"))
    try FileManager.default.setAttributes(
      [.posixPermissions: 0o555], ofItemAtPath: sandbox.inbox.path)

    let result = try sandbox.reader.read(file)

    #expect(result.bytes == Data("a".utf8))
    #expect(exists(file))
  }

  @Test("T05 cleanup empties Documents/Inbox and leaves everything else")
  func cleanupEmptiesOnlyInbox() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let one = try write(Data("1".utf8), to: sandbox.inbox.appendingPathComponent("1.csv"))
    let nested = sandbox.inbox.appendingPathComponent("pasta", isDirectory: true)
    try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
    let two = try write(Data("2".utf8), to: nested.appendingPathComponent("2.ofx"))
    let sibling = try write(Data("s".utf8), to: sandbox.outside.appendingPathComponent("s.csv"))
    let temp = try write(Data("t".utf8), to: sandbox.temporary.appendingPathComponent("t.csv"))

    sandbox.reader.removeLeftovers()

    #expect(!exists(one))
    #expect(!exists(two))
    #expect(exists(sandbox.inbox))
    #expect(exists(sibling))
    #expect(exists(temp))
  }

  @Test("T05 cleanup also empties the folder where the picker leaves its copies")
  func cleanupEmptiesPickerInbox() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let bundleId = try #require(Bundle.main.bundleIdentifier)
    let pickerInbox = sandbox.temporary
      .appendingPathComponent("\(bundleId)-Inbox", isDirectory: true)
    try FileManager.default.createDirectory(at: pickerInbox, withIntermediateDirectories: true)
    let stale = try write(Data("1".utf8), to: pickerInbox.appendingPathComponent("velho.csv"))
    let other = try write(Data("2".utf8), to: sandbox.temporary.appendingPathComponent("outro"))

    sandbox.reader.removeLeftovers()

    #expect(!exists(stale))
    #expect(exists(other))
  }

  @Test("T05 cleanup keeps the files that are opening the app right now")
  func cleanupKeepsFilesBeingOpened() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let opening = try write(Data("1".utf8), to: sandbox.inbox.appendingPathComponent("novo.csv"))
    let stale = try write(Data("2".utf8), to: sandbox.inbox.appendingPathComponent("velho.csv"))

    sandbox.reader.removeLeftovers(keeping: [opening])

    #expect(exists(opening))
    #expect(!exists(stale))
  }

  @Test("T05 cleanup with a missing Inbox does nothing")
  func cleanupWithoutInboxDoesNothing() throws {
    let sandbox = try makeSandbox()
    defer { remove(sandbox) }
    let reader = StatementFileReader(
      inbox: sandbox.root.appendingPathComponent("nao-existe", isDirectory: true),
      temporary: sandbox.temporary)

    reader.removeLeftovers()

    #expect(exists(sandbox.outside))
  }
}
