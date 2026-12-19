import Foundation
import os

struct StatementFile: Equatable {
  let name: String
  let bytes: Data
}

struct StatementFileError: Error, Equatable {
  let code: String
  let message: String

  static let tooLarge = StatementFileError(code: "too_large", message: "Arquivo maior que 5 MB")
  static let unreadable = StatementFileError(
    code: "unreadable", message: "Não foi possível ler o arquivo")
}

struct StatementFileReader {
  static let maxBytes = 5 * 1024 * 1024
  private static let logger = Logger(
    subsystem: "com.vilanir.vilanance", category: "statement-files")

  let inbox: URL
  let temporary: URL
  let maxBytes: Int

  init(
    inbox: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Inbox", isDirectory: true),
    temporary: URL = FileManager.default.temporaryDirectory,
    maxBytes: Int = StatementFileReader.maxBytes
  ) {
    self.inbox = inbox
    self.temporary = temporary
    self.maxBytes = maxBytes
  }

  func read(_ url: URL) throws -> StatementFile {
    let scoped = url.startAccessingSecurityScopedResource()
    defer {
      if scoped { url.stopAccessingSecurityScopedResource() }
      removeCopy(url)
    }
    do {
      return StatementFile(name: url.lastPathComponent, bytes: try coordinatedRead(url))
    } catch let error as StatementFileError {
      throw error
    } catch {
      throw StatementFileError.unreadable
    }
  }

  func removeLeftovers(keeping: [URL] = []) {
    let kept = keeping.map { $0.resolvingSymlinksInPath().pathComponents }
    for folder in [inbox, pickerInbox] {
      removeLeftovers(in: folder, keeping: kept)
    }
  }

  private var pickerInbox: URL {
    temporary.appendingPathComponent(
      "\(Bundle.main.bundleIdentifier ?? "")-Inbox", isDirectory: true)
  }

  private func removeLeftovers(in folder: URL, keeping kept: [[String]]) {
    guard
      let entries = try? FileManager.default.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: nil)
    else { return }
    for entry in entries {
      let components = entry.resolvingSymlinksInPath().pathComponents
      let isKept = kept.contains {
        $0 == components || StatementFileReader.isInside(components, of: $0)
      }
      if !isKept { remove(entry) }
    }
  }

  private func coordinatedRead(_ url: URL) throws -> Data {
    var coordinationError: NSError?
    var outcome: Result<Data, Error> = .failure(StatementFileError.unreadable)
    NSFileCoordinator().coordinate(
      readingItemAt: url, options: .withoutChanges, error: &coordinationError
    ) { readable in
      outcome = Result { try readLimited(readable) }
    }
    if coordinationError != nil { throw StatementFileError.unreadable }
    return try outcome.get()
  }

  private func readLimited(_ url: URL) throws -> Data {
    let handle = try FileHandle(forReadingFrom: url)
    defer { try? handle.close() }
    let limit = maxBytes + 1
    var data = Data()
    while data.count < limit {
      guard let chunk = try handle.read(upToCount: limit - data.count), !chunk.isEmpty else {
        break
      }
      data.append(chunk)
    }
    if data.count > maxBytes { throw StatementFileError.tooLarge }
    return data
  }

  private func removeCopy(_ url: URL) {
    let components = url.resolvingSymlinksInPath().pathComponents
    let isCopy = [inbox, temporary].contains {
      StatementFileReader.isInside($0.resolvingSymlinksInPath().pathComponents, of: components)
    }
    if isCopy { remove(url) }
  }

  private func remove(_ url: URL) {
    do {
      try FileManager.default.removeItem(at: url)
    } catch {
      let nsError = error as NSError
      if nsError.domain == NSCocoaErrorDomain && nsError.code == NSFileNoSuchFileError { return }
      StatementFileReader.logger.error(
        "T05: could not delete an imported copy (code \(nsError.code, privacy: .public))")
    }
  }

  private static func isInside(_ folder: [String], of path: [String]) -> Bool {
    path.count > folder.count && Array(path.prefix(folder.count)) == folder
  }
}
