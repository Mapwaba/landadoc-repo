import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A session that signs in and out without the phone's secure storage
class FakeSession extends Session {
  FakeSession() : super(role: 'Patient');

  int logouts = 0;

  void signIn() {
    loading = false;
    api.accessToken = 'token';
    notifyListeners();
  }

  @override
  Future<void> logout() async {
    logouts++;
    api.accessToken = null;
    notifyListeners();
  }
}

Future<FakeSession> startApp(WidgetTester tester, {bool signedInAtLaunch = true}) async {
  final l10n = L10n();
  final session = FakeSession();
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: l10n),
      ChangeNotifierProvider<Session>.value(value: session),
    ],
    child: MaterialApp(
      navigatorKey: IdleGuard.navigatorKey,
      scaffoldMessengerKey: IdleGuard.messengerKey,
      builder: (context, child) => IdleGuard(child: child!),
      home: const Scaffold(body: Center(child: Text('home'))),
    ),
  ));
  if (signedInAtLaunch) {
    session.signIn();
    await tester.pumpAndSettle();
  }
  return session;
}

const question = 'Êtes-vous toujours là ?';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('asks after 5 minutes without a touch, logs out 60 seconds later', (tester) async {
    final session = await startApp(tester);

    await tester.pump(const Duration(minutes: 4, seconds: 59));
    expect(find.text(question), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text(question), findsOneWidget);
    expect(session.logouts, 0);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(session.logouts, 1);
    expect(find.text(question), findsNothing);
  });

  testWidgets('a touch starts the 5 minutes again', (tester) async {
    final session = await startApp(tester);

    await tester.pump(const Duration(minutes: 4));
    await tester.tap(find.text('home'));
    await tester.pump(const Duration(minutes: 4));
    expect(find.text(question), findsNothing);

    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(find.text(question), findsOneWidget);
    expect(session.logouts, 0);
  });

  testWidgets('Continue keeps the user signed in', (tester) async {
    final session = await startApp(tester);

    await tester.pump(const Duration(minutes: 5, seconds: 1));
    await tester.tap(find.text('Continuer'));
    await tester.pump();
    expect(find.text(question), findsNothing);

    await tester.pump(const Duration(minutes: 2));
    expect(session.logouts, 0);
    expect(session.signedIn, isTrue);
  });

  testWidgets('Log out in the question logs out at once', (tester) async {
    final session = await startApp(tester);

    await tester.pump(const Duration(minutes: 5, seconds: 1));
    await tester.tap(find.text('Se déconnecter'));
    await tester.pump();
    expect(session.logouts, 1);
  });

  testWidgets('back after a long time in the background: logged out straight away', (tester) async {
    final session = await startApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 20));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(session.logouts, 1);
  });

  testWidgets('launched long after the last touch: logged out straight away', (tester) async {
    SharedPreferences.setMockInitialValues({
      'landadoc_last_active_patient': DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
    });
    final session = await startApp(tester, signedInAtLaunch: false);
    session.signIn(); // the saved session is restored
    await tester.pump();
    await tester.pump();
    expect(session.logouts, 1);
  });
}
