import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/home_feed.dart';
import 'package:opportunet/main.dart';

void main() {
  test('a listing is featured through its last paid day', () {
    final data = {'featuredUntil': Timestamp.fromDate(DateTime(2027, 1, 31))};
    expect(isFeatured(data, now: DateTime(2027, 1, 30)), isTrue);
    expect(isFeatured(data, now: DateTime(2027, 1, 31, 23, 59)), isTrue);
    expect(isFeatured(data, now: DateTime(2027, 2, 1)), isFalse);
  });

  test('no date, or one that cannot be read, is not featured', () {
    expect(isFeatured({}), isFalse);
    expect(isFeatured({'featuredUntil': true}), isFalse);
    expect(isFeatured({'featuredUntil': 'soon'}), isFalse);
  });

  for (final (language, label) in [('en', 'Featured'), ('ka', 'გამორჩეული')]) {
    testWidgets('the card shows the label only while featured ($language)',
        (tester) async {
      Future<void> show(DateTime until) => tester.pumpWidget(MaterialApp(
            locale: Locale(language),
            localizationsDelegates: MyApp.localizationDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: OpportunityCard(
                big: false,
                data: {
                  'title': 'Summer school',
                  kCategoryField: 'camps',
                  'featuredUntil': Timestamp.fromDate(until),
                },
              ),
            ),
          ));

      final now = DateTime.now();
      await show(now.add(const Duration(days: 3)));
      await tester.pump();
      expect(find.text(label), findsOneWidget);

      await show(now.subtract(const Duration(days: 3)));
      await tester.pump();
      expect(find.text(label), findsNothing);
    });
  }
}
