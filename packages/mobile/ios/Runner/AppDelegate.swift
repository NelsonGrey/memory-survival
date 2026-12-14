import AppTrackingTransparency
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TrackingAuthorizationPlugin") {
      TrackingAuthorizationPlugin.register(with: registrar)
    }
  }
}

/// Shows the App Tracking Transparency prompt for
/// lib/shell/consent/tracking_authorization.dart. The channel name must match
/// TrackingAuthorization.channelName there.
final class TrackingAuthorizationPlugin: NSObject, FlutterPlugin {
  private var activeObserver: NSObjectProtocol?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.memorysurvival/tracking", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(TrackingAuthorizationPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "requestAuthorization" else {
      result(FlutterMethodNotImplemented)
      return
    }
    let status = ATTrackingManager.trackingAuthorizationStatus
    guard status == .notDetermined else {
      // Already answered, possibly in the UMP flow: no second prompt.
      result(Self.describe(status))
      return
    }
    // iOS drops the request without showing anything unless the app is
    // active, which it may not be yet while the app is still launching.
    if UIApplication.shared.applicationState == .active {
      request(result)
      return
    }
    activeObserver = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { [weak self] _ in
      guard let self = self else { return }
      if let observer = self.activeObserver {
        NotificationCenter.default.removeObserver(observer)
      }
      self.activeObserver = nil
      self.request(result)
    }
  }

  private func request(_ result: @escaping FlutterResult) {
    ATTrackingManager.requestTrackingAuthorization { status in
      DispatchQueue.main.async {
        result(Self.describe(status))
      }
    }
  }

  private static func describe(_ status: ATTrackingManager.AuthorizationStatus) -> String {
    switch status {
    case .authorized: return "authorized"
    case .denied: return "denied"
    case .restricted: return "restricted"
    case .notDetermined: return "notDetermined"
    @unknown default: return "unknown"
    }
  }
}
