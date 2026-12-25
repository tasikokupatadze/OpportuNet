import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/authgate.dart';
import 'package:opportunet/main.dart';

/// An account that has not confirmed its email yet.
class _UnverifiedUser implements User {
  int emailsSent = 0;

  @override
  String get uid => 'nino';

  @override
  Future<void> sendEmailVerification(
      [ActionCodeSettings? actionCodeSettings]) async {
    emailsSent++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> open(WidgetTester tester, User user,
      Future<bool> Function({bool refresh}) check) async {
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: MyApp.localizationDelegates,
      home: checkProfileScreen(user, check),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a new email can be requested even when the profile fails to load',
      (tester) async {
    final user = _UnverifiedUser();
    await open(tester, user, ({bool refresh = false}) async {
      throw StateError('offline');
    });
    await tester.tap(find.text('Send the email again'));
    await tester.pumpAndSettle();
    expect(user.emailsSent, 1);
  });

  testWidgets('a new email can be requested before confirming',
      (tester) async {
    final user = _UnverifiedUser();
    await open(tester, user, ({bool refresh = false}) async => false);
    await tester.tap(find.text('Send the email again'));
    await tester.pumpAndSettle();
    expect(user.emailsSent, 1);
  });
}
