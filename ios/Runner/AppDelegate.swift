import Flutter
import UIKit
import Photos
import LocalAuthentication
import ContactsUI

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CNContactPickerDelegate {
  private var activityShareChannel: FlutterMethodChannel?
  private var faceIdChannel: FlutterMethodChannel?
  private var communityContactsChannel: FlutterMethodChannel?
  private weak var activePicker: CNContactPickerViewController?
  private var contactResult: FlutterResult?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    let registry = engineBridge.pluginRegistry
    if !registry.hasPlugin("BYNDBandPlugin"),
       let registrar = registry.registrar(forPlugin: "BYNDBandPlugin") {
      BYNDBandPlugin.register(with: registrar)
    }
    let contacts = FlutterMethodChannel(name: "com.bynd/community_contacts", binaryMessenger: messenger)
    communityContactsChannel = contacts
    contacts.setMethodCallHandler { [weak self] call, result in
      guard call.method == "pickEmail" else { result(FlutterMethodNotImplemented); return }
      guard let self else { result(FlutterError(code: "contacts_unavailable", message: nil, details: nil)); return }
      self.pickContactEmail(result)
    }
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

  private func pickContactEmail(_ result: @escaping FlutterResult) {
    guard contactResult == nil else { result(FlutterError(code: "busy", message: nil, details: nil)); return }
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive }
      .flatMap(\.windows)
    guard var presenter = windows.first(where: \.isKeyWindow)?.rootViewController else {
      result(FlutterError(code: "contacts_unavailable", message: nil, details: nil))
      return
    }
    while let presented = presenter.presentedViewController { presenter = presented }
    guard presenter.viewIfLoaded?.window != nil, !presenter.isBeingDismissed,
          !presenter.isBeingPresented else {
      result(FlutterError(code: "contacts_unavailable", message: nil, details: nil))
      return
    }
    let picker = CNContactPickerViewController()
    picker.delegate = self
    picker.displayedPropertyKeys = [CNContactEmailAddressesKey]
    picker.predicateForEnablingContact = NSPredicate(format: "emailAddresses.@count > 0")
    picker.predicateForSelectionOfContact = NSPredicate(value: false)
    picker.predicateForSelectionOfProperty = NSPredicate(format: "key == %@", CNContactEmailAddressesKey)
    activePicker = picker
    contactResult = result
    presenter.present(picker, animated: true)
  }

  func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    guard picker === activePicker else { return }
    activePicker = nil
    let result = contactResult
    contactResult = nil
    result?(nil)
  }

  func contactPicker(_ picker: CNContactPickerViewController, didSelect property: CNContactProperty) {
    guard picker === activePicker else { return }
    activePicker = nil
    let result = contactResult
    contactResult = nil
    if let address = property.value as? String, !address.isEmpty {
      result?(address)
    } else {
      result?(FlutterError(code: "contact_email_missing", message: nil, details: nil))
    }
  }
}
