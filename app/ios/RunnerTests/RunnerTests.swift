import Foundation
import Testing
import UIKit

@testable import Runner

struct RunnerTests {

  private func makeTempParent() throws -> URL {
    let parent = FileManager.default.temporaryDirectory
      .appendingPathComponent("vilanance-r13-4-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
    return parent
  }

  private func isExcluded(_ path: URL) throws -> Bool? {
    let fresh = URL(fileURLWithPath: path.path, isDirectory: true)
    return try fresh.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
  }

  @Test("R13.4 creates a missing folder and keeps it out of the backup")
  func createsMissingFolderOutOfBackup() throws {
    let parent = try makeTempParent()
    defer { try? FileManager.default.removeItem(at: parent) }
    let target = parent.appendingPathComponent("Application Support", isDirectory: true)
    #expect(!FileManager.default.fileExists(atPath: target.path))

    try AppDelegate.excludeFromBackup(directory: target)

    var isDirectory: ObjCBool = false
    #expect(FileManager.default.fileExists(atPath: target.path, isDirectory: &isDirectory))
    #expect(isDirectory.boolValue)
    #expect(try isExcluded(target) == true)
  }

  @Test("R13.4 marks an existing folder and leaves its file intact")
  func marksExistingFolderKeepingFile() throws {
    let parent = try makeTempParent()
    defer { try? FileManager.default.removeItem(at: parent) }
    let target = parent.appendingPathComponent("Application Support", isDirectory: true)
    try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
    let file = target.appendingPathComponent("vilanance.db")
    let payload = Data("conteudo".utf8)
    try payload.write(to: file)
    #expect(try isExcluded(target) == false)

    try AppDelegate.excludeFromBackup(directory: target)

    #expect(try isExcluded(target) == true)
    #expect(try Data(contentsOf: file) == payload)
  }

  @Test("R13.4 leaves the hosted app's Application Support out of the backup")
  func hostApplicationSupportIsExcluded() throws {
    let support = try #require(
      FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first)
    #expect(try isExcluded(support) == true)
  }

}
