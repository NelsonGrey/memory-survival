import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Asks iOS for App Tracking Transparency permission when nothing has asked
/// yet.
///
/// The UMP SDK shows the ATT prompt only when an IDFA explainer message is
/// published for this AdMob app. Without one, the app carries
/// `NSUserTrackingUsageDescription`, declares tracking at submission, and
/// never shows the prompt, which App Review rejects (Guideline 5.1.2). This
/// asks directly once UMP is done. When UMP has already asked, iOS returns the
/// stored answer and shows nothing, so the player never sees it twice.
///
/// The native side is `TrackingAuthorizationPlugin` in
/// `ios/Runner/AppDelegate.swift`. Every other platform returns null.
class TrackingAuthorization {
  TrackingAuthorization({
    MethodChannel? channel,
    this.platform,
    this.cap = const Duration(seconds: 60),
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'com.memorysurvival/tracking';

  final MethodChannel _channel;

  /// The platform to act for; [defaultTargetPlatform] when null.
  final TargetPlatform? platform;

  /// Startup waits on this. The system alert stays on screen past the cap,
  /// so the cap only matters for a native call that never answers.
  final Duration cap;

  /// Returns `authorized`, `denied`, `restricted`, `notDetermined` or
  /// `unknown` on iOS, and null elsewhere or when the call fails.
  Future<String?> requestIfNeeded() async {
    final target = platform ?? defaultTargetPlatform;
    if (kIsWeb || target != TargetPlatform.iOS) return null;
    try {
      return await _channel
          .invokeMethod<String>('requestAuthorization')
          .timeout(cap);
    } on TimeoutException {
      return null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
