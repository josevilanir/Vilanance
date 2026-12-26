import Flutter
import UIKit
import os

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let logger = Logger(subsystem: "com.vilanir.vilanance", category: "backup")

  static func excludeFromBackup(directory: URL) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var target = directory
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try target.setResourceValues(values)
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let support = FileManager.default.urls(
      for: .applicationSupportDirectory, in: .userDomainMask
    ).first {
      do {
        try AppDelegate.excludeFromBackup(directory: support)
      } catch {
        let code = (error as NSError).code
        AppDelegate.logger.error(
          "R13.4: could not exclude Application Support from backup (code \(code, privacy: .public))")
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    StatementFilesChannel.shared.attach(to: messenger)
    TextShareChannel.shared.attach(to: messenger)
  }
}
