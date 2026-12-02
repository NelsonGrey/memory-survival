import 'package:flutter_test/flutter_test.dart';
import 'package:memory_survival/app/app_services.dart';
import 'package:memory_survival/gamecenter/fake_game_center_progress_service.dart';
import 'package:memory_survival/gamecenter/game_center_connection.dart';
import 'package:memory_survival/main.dart';
import 'package:memory_survival/shell/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('app starts on the home screen and opens Settings', (
    tester,
  ) async {
    final auth = FakePlatformGameAuthService();
    final services = AppServices(
      connection: GameCenterConnection(auth: auth, supported: true),
      consent: FakeConsentService(),
      entitlement: FakeEntitlementService(),
      ads: FakeAdService(),
      auth: auth,
      progress: FakeGameCenterProgressService(),
      openUrl: (_) async {},
    );
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MemorySurvivalApp(services: services));
    await tester.pumpAndSettle();

    // First visit offers Game Center; decline it to reach the home screen.
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    // The wordmark is an image; its header semantics carry the name.
    expect(find.bySemanticsLabel('Memory Survival'), findsOneWidget);

    await tester.ensureVisible(find.text('Settings'));

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    semantics.dispose();
  });
}
