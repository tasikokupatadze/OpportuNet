import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/home_feed.dart';
import 'package:opportunet/main.dart';
import 'package:opportunet/opportunity_stats.dart';
import 'package:opportunet/saved_opportunities.dart';
import 'package:opportunet/sponsored.dart';

Widget _app(Widget body, String language) => MaterialApp(
      theme: appTheme(Brightness.light),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: MyApp.localizationDelegates,
      home: Scaffold(body: body),
    );

void main() {
  final now = DateTime(2027, 1, 31, 18);

  Map<String, dynamic> listing(String id, {String? until, String? deadline}) =>
      {
        kIdField: id,
        kCategoryField: 'camps',
        'title': id,
        if (until != null) 'sponsoredUntil': until,
        if (deadline != null) 'deadline': deadline,
      };

  List<String> ids(List<Map<String, dynamic>> items) =>
      [for (final item in items) item[kIdField] as String];

  test('a listing is sponsored through its last paid day', () {
    final data = {'sponsoredUntil': Timestamp.fromDate(DateTime(2027, 1, 31))};
    expect(isSponsored(data, now: DateTime(2027, 1, 30)), isTrue);
    expect(isSponsored(data, now: DateTime(2027, 1, 31, 23, 59)), isTrue);
    expect(isSponsored(data, now: DateTime(2027, 2, 1)), isFalse);
  });

  test('no date, an unreadable one, or a closed listing is not sponsored', () {
    expect(isSponsored({}), isFalse);
    expect(isSponsored({'sponsoredUntil': true}), isFalse);
    expect(isSponsored({'sponsoredUntil': 'soon'}), isFalse);
    expect(
        isSponsored(listing('x', until: '2027-03-01', deadline: '2027-01-30'),
            now: now),
        isFalse);
  });

  test('sponsored listings come first and the rest keep their order', () {
    final items = [
      listing('c'),
      listing('paid', until: '2027-02-10'),
      listing('a'),
      listing('over', until: '2027-01-30'),
    ];
    expect(ids(sponsoredFirst(items, now: now)), ['paid', 'c', 'a', 'over']);
    expect(ids(sponsoredFirst([listing('b'), listing('a')], now: now)),
        ['b', 'a']);
  });

  test('two at a time, and more than two take turns', () {
    final items = [
      listing('free'),
      for (final id in ['p1', 'p2', 'p3']) listing(id, until: '2027-02-28'),
    ];
    final firsts = <String, int>{};
    for (var day = 1; day <= 3; day++) {
      final shown = ids(sponsoredFirst(items, now: DateTime(2027, 2, day)));
      expect(shown.toSet().length, 4);
      // The third keeps its usual place, after the listing that was first.
      expect(shown[2], 'free');
      for (final id in shown.take(2)) {
        firsts[id] = (firsts[id] ?? 0) + 1;
      }
    }
    expect(firsts, {'p1': 2, 'p2': 2, 'p3': 2});
  });

  test('alerts are added up in the window only', () {
    final days = {
      '2027-01-01': {'alert': 50},
      '2027-01-20': {'view': 4, 'alert': 30},
      '2027-01-25': {'view': 2},
    };
    expect(sumAlertDays(days, '2027-01-15'), 30);
    expect(sumAlertDays(null, '2027-01-15'), 0);
  });

  for (final (language, label) in [
    ('en', 'Sponsored'),
    ('ka', 'სპონსორირებული')
  ]) {
    testWidgets('the card shows the label only while sponsored ($language)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Future<void> show(int days) async {
        await tester.pumpWidget(_app(
          OpportunityCard(big: false, data: {
            ...listing('Summer school'),
            'sponsoredUntil': Timestamp.fromDate(
                DateTime.now().add(Duration(days: days))),
          }),
          language,
        ));
        await tester.pump();
      }

      await show(3);
      expect(find.text(label), findsOneWidget);
      await show(-3);
      expect(find.text(label), findsNothing);
    });
  }

  testWidgets('alerts are off until chosen, and only from age 16',
      (tester) async {
    final chosen = <bool>[];
    Future<void> show({int? age, bool on = false}) => tester.pumpWidget(_app(
        SponsoredAlertsTile(age: age, on: on, onChanged: chosen.add), 'en'));
    bool shownOn() =>
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

    await show(age: 16);
    expect(shownOn(), isFalse);
    await tester.tap(find.byType(SwitchListTile));
    expect(chosen, [true]);

    for (final age in [15, null]) {
      await show(age: age, on: true);
      expect(shownOn(), isFalse);
      await tester.tap(find.byType(SwitchListTile));
      expect(find.textContaining('from age 16'), findsOneWidget);
    }
    expect(chosen, [true]);
  });

  test('the report lists what the sponsor got', () {
    final report = sponsorReport(
        lookupAppLocalizations(const Locale('en')),
        'Maths camp',
        'Jan 31, 2027',
        30,
        {'view': 12, 'save': 3, 'share': 1},
        40);
    expect(
        report,
        startsWith('OpportuNet: Maths camp\n'
            'Sponsored until Jan 31, 2027\n\nLast 30 days\n'
            'Views: 12\nSaves: 3\nShares: 1\nAlerts sent: 40\n'));
  });
}
