import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/home_feed.dart';
import 'package:opportunet/main.dart';

Widget _app(Widget home, String language) => MaterialApp(
      theme: appTheme(Brightness.light),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: MyApp.localizationDelegates,
      home: Scaffold(body: home),
    );

void main() {
  for (final language in ['en', 'ka']) {
    testWidgets('all interests fit a small phone ($language)', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(
          SingleChildScrollView(
              child: InterestChips(interests: kFilterSubjects.toSet())),
          language));
      expect(find.byType(Chip), findsNWidgets(kFilterSubjects.length));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unknown interests are left out', (tester) async {
    await tester.pumpWidget(
        _app(const InterestChips(interests: {'maths', 'x'}), 'en'));
    expect(find.byType(Chip), findsOneWidget);
    expect(find.text('Maths'), findsOneWidget);
  });
}
