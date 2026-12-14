import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_survival/shell/consent/tracking_authorization.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(TrackingAuthorization.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('asks iOS for tracking permission and returns the answer', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return 'denied';
    });
    final answer = await TrackingAuthorization(
      platform: TargetPlatform.iOS,
    ).requestIfNeeded();
    expect(calls, ['requestAuthorization']);
    expect(answer, 'denied');
  });

  test('does nothing on Android', () async {
    var called = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      called = true;
      return 'authorized';
    });
    final answer = await TrackingAuthorization(
      platform: TargetPlatform.android,
    ).requestIfNeeded();
    expect(called, isFalse);
    expect(answer, isNull);
  });

  test('a missing or failing native side never blocks startup', () async {
    expect(
      await TrackingAuthorization(
        platform: TargetPlatform.iOS,
      ).requestIfNeeded(),
      isNull,
    );
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'boom');
    });
    expect(
      await TrackingAuthorization(
        platform: TargetPlatform.iOS,
      ).requestIfNeeded(),
      isNull,
    );
  });

  test('a native call that never answers is capped', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) => Completer<String>().future,
    );
    final answer = await TrackingAuthorization(
      platform: TargetPlatform.iOS,
      cap: const Duration(milliseconds: 50),
    ).requestIfNeeded();
    expect(answer, isNull);
  });

  test('the iOS side registers the same channel and asks only when needed', () {
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(swift, contains('"${TrackingAuthorization.channelName}"'));
    expect(
      swift,
      contains('TrackingAuthorizationPlugin.register(with: registrar)'),
    );
    expect(swift, contains('ATTrackingManager.requestTrackingAuthorization'));
    expect(swift, contains('guard status == .notDetermined'));
  });
}
