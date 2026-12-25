import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/ai_chat.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/login.dart';
import 'package:opportunet/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, String language) => MaterialApp(
      theme: appTheme(Brightness.light),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: MyApp.localizationDelegates,
      home: home,
    );

void main() {
  for (final language in ['en', 'ka']) {
    testWidgets('login offers Apple on iPhone and fits ($language)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await tester.pumpWidget(_app(const LoginScreen(), language));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.apple), findsOneWidget);
      expect(find.byType(LegalText), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('login hides Apple on Android', (tester) async {
    await tester.pumpWidget(_app(const LoginScreen(), 'en'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.apple), findsNothing);
  });

  testWidgets('Ask AI needs consent once per account', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late BuildContext context;
    await tester.pumpWidget(_app(Builder(builder: (c) {
      context = c;
      return const SizedBox();
    }), 'en'));
    await tester.pumpAndSettle();

    Future<bool> ask(String uid, String? answer) async {
      final result = hasAiConsent(context, uid);
      await tester.pumpAndSettle();
      if (answer == null) {
        expect(find.byType(AlertDialog), findsNothing);
      } else {
        expect(find.textContaining('Anthropic'), findsOneWidget);
        await tester.tap(find.text(answer));
        await tester.pumpAndSettle();
      }
      return result;
    }

    expect(await ask('a', 'Not now'), isFalse);
    expect(await ask('a', 'Allow'), isTrue);
    expect(await ask('a', null), isTrue);
    expect(await ask('b', 'Not now'), isFalse);
  });
}
