import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/ai_chat.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/guest.dart';
import 'package:opportunet/login.dart';
import 'package:opportunet/main.dart';
import 'package:opportunet/moderation.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, [String language = 'en']) => MaterialApp(
      theme: appTheme(Brightness.light),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: MyApp.localizationDelegates,
      home: home,
    );

void main() {
  setUp(() => browsingAsGuest.value = false);

  testWidgets('login can be skipped', (tester) async {
    await tester.pumpWidget(_app(const LoginScreen()));
    await tester.pumpAndSettle();
    final skip = find.text('Continue without an account');
    await tester.ensureVisible(skip);
    await tester.tap(skip);
    expect(browsingAsGuest.value, isTrue);
  });

  for (final language in ['en', 'ka']) {
    testWidgets('guest tabs fit a small phone ($language)', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
          _app(const GuestHomeScreen(feed: Text('listings')), language));
      await tester.pumpAndSettle();
      expect(find.text('listings').hitTestable(), findsOneWidget);

      for (final icon in [
        Icons.forum_outlined,
        Icons.auto_awesome_outlined,
        Icons.person_outline_rounded,
      ]) {
        await tester.tap(find.descendant(
            of: find.byType(NavigationBar), matching: find.byIcon(icon)));
        await tester.pumpAndSettle();
        expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      expect(find.byType(AppSettingsTiles), findsOneWidget);
    });
  }

  testWidgets('a guest who needs an account is taken to login from any screen',
      (tester) async {
    browsingAsGuest.value = true;
    await tester.pumpWidget(_app(const Text('root')));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => askGuestToLogIn(context, 'Needs an account'),
            child: const Text('save'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(find.text('Needs an account'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(browsingAsGuest.value, isTrue);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in or sign up'));
    await tester.pumpAndSettle();
    expect(browsingAsGuest.value, isFalse);
    expect(find.text('root'), findsOneWidget);
  });

  testWidgets('AI sharing can be turned off again', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester
        .pumpWidget(_app(const Scaffold(body: AiConsentTile(uid: 'a'))));
    await tester.pumpAndSettle();
    bool isOn() =>
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;
    expect(isOn(), isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(isOn(), isTrue);
    expect(await aiConsentGiven('a'), isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(isOn(), isFalse);
    // A question already on its way checks this just before it is sent.
    expect(await aiConsentGiven('a'), isFalse);
    // Ask AI asks again before it sends anything.
    final asked = hasAiConsent(tester.element(find.byType(Switch)), 'a');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    expect(await asked, isFalse);
  });

  testWidgets('community rules are accepted once per account', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(_app(const Scaffold(body: Text('post'))));
    final context = tester.element(find.text('post'));

    final declined = acceptsCommunityRules(context, 'a');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    expect(await declined, isFalse);

    await tester.pumpAndSettle();
    final accepted = acceptsCommunityRules(context, 'a');
    await tester.pumpAndSettle();
    await tester.tap(find.text('I agree'));
    expect(await accepted, isTrue);
    await tester.pumpAndSettle();
    expect(await acceptsCommunityRules(context, 'a'), isTrue);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
