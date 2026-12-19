import Flutter
import UIKit
import XCTest

final class RunnerTests: XCTestCase {
  @MainActor
  func testBandPluginIsPublishedOnTheRunningEngine() throws {
    let controller = try XCTUnwrap(UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .compactMap { $0.rootViewController as? FlutterViewController }
      .first)
    let engine = try XCTUnwrap(controller.engine)
    XCTAssertTrue(engine.hasPlugin("BYNDBandPlugin"))
    let plugin = try XCTUnwrap(engine.valuePublished(byPlugin: "BYNDBandPlugin"))
    XCTAssertTrue(plugin is FlutterPlugin)
  }

  func testHostDeclaresCapabilitiesUsedByPlatformChannels() throws {
    let info = try XCTUnwrap(Bundle.main.infoDictionary)
    for key in ["NSFaceIDUsageDescription", "NSBluetoothAlwaysUsageDescription",
                "NSPhotoLibraryAddUsageDescription", "NSLocationWhenInUseUsageDescription"] {
      XCTAssertFalse(try XCTUnwrap(info[key] as? String, key).isEmpty)
    }
    let modes = try XCTUnwrap(info["UIBackgroundModes"] as? [String])
    XCTAssertTrue(Set(["bluetooth-central", "location", "remote-notification"]).isSubset(of: Set(modes)))
    let types = try XCTUnwrap(info["CFBundleURLTypes"] as? [[String: Any]])
    let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
    let url = try XCTUnwrap(Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist"))
    let google = try XCTUnwrap(NSDictionary(contentsOf: url))
    let callback = try XCTUnwrap(google["REVERSED_CLIENT_ID"] as? String)
    XCTAssertTrue(schemes.contains(callback))
  }
}
