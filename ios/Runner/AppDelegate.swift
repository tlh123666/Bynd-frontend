import Flutter
import UIKit
import Photos
import LocalAuthentication

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var activityShareChannel: FlutterMethodChannel?
  private var bandPlugin: BYNDBandPlugin?
  private var faceIdChannel: FlutterMethodChannel?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    bandPlugin = BYNDBandPlugin(messenger: messenger)
    let faceId = FlutterMethodChannel(name: "com.bynd/face_id", binaryMessenger: messenger)
    faceIdChannel = faceId
    faceId.setMethodCallHandler { call, result in
      let context = LAContext()
      let available = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        && context.biometryType == .faceID
      switch call.method {
      case "available":
        result(available)
      case "authenticate":
        guard available, let reason = call.arguments as? String, !reason.isEmpty else {
          result(false)
          return
        }
        context.localizedFallbackTitle = ""
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { authenticated, _ in
          DispatchQueue.main.async { result(authenticated) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    let channel = FlutterMethodChannel(name: "com.bynd.activity/share_image", binaryMessenger: messenger)
    activityShareChannel = channel
    channel.setMethodCallHandler { call, result in
      guard let args = call.arguments as? [String: Any],
            let png = args["png"] as? FlutterStandardTypedData, !png.data.isEmpty else {
        result(FlutterError(code: "invalid_image", message: "Missing PNG", details: nil)); return
      }
      switch call.method {
      case "whatsapp", "instagram":
        let scheme = call.method == "whatsapp" ? "whatsapp://app" : "instagram://app"
        guard let url = URL(string: scheme), UIApplication.shared.canOpenURL(url) else {
          result(FlutterError(code: "target_missing", message: "Target app unavailable", details: nil)); return
        }
        // 使用系统分享面板，由用户选择已安装应用的分享扩展。
        result("system_share")
      case "copy":
        UIPasteboard.general.setData(png.data, forPasteboardType: "public.png")
        result(nil)
      case "save":
        let save: (PHAuthorizationStatus) -> Void = { status in
          guard status == .authorized || status == .limited else {
            DispatchQueue.main.async { result(FlutterError(code: "permission_denied", message: "Photo access denied", details: nil)) }; return
          }
          PHPhotoLibrary.shared().performChanges({
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png.data, options: nil)
          }) { success, error in
            DispatchQueue.main.async { result(success ? nil : FlutterError(code: "operation_failed", message: error?.localizedDescription, details: nil)) }
          }
        }
        if #available(iOS 14, *) { PHPhotoLibrary.requestAuthorization(for: .addOnly, handler: save) }
        else { PHPhotoLibrary.requestAuthorization(save) }
      default: result(FlutterMethodNotImplemented)
      }
    }
  }
}
