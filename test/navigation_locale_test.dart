import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/main.dart';

void main() {
  testWidgets(
      'home tabs stay visible and usable when switching English to Georgian and back',
      (tester) async {
    // Phone-sized screen with large text: Georgian labels are much longer
    // than English and only break the bar when space is tight.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var locale = const Locale('en');
    var selectedIndex = 3;
    late StateSetter update;
    await tester.pumpWidget(StatefulBuilder(builder: (context, setState) {
      update = setState;
      return MaterialApp(
        theme: appTheme(Brightness.light),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: MyApp.localizationDelegates,
        home: Scaffold(
          bottomNavigationBar: HomeNavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) =>
                update(() => selectedIndex = index),
          ),
        ),
      );
    }));
    await tester.pumpAndSettle();
    expect(find.text('Home').hitTestable(), findsOneWidget);
    update(() => locale = const Locale('ka'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final label in ['მთავარი', 'ფორუმი', 'ჰკითხე AI-ს', 'პროფილი']) {
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3);
    await tester.tap(find.text('ფორუმი'));
    await tester.pumpAndSettle();
    expect(selectedIndex, 1);
    update(() => locale = const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('Community').hitTestable(), findsOneWidget);
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1);
    expect(tester.takeException(), isNull);
  });
}
