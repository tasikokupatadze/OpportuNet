import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/delete_account.dart';
import 'package:opportunet/main.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    required Future<void> Function(String? password) onDelete,
    bool needsPassword = true,
    String language = 'en',
  }) async {
    // Small phone with large text, where long Georgian words overflow first.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: MyApp.localizationDelegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => DeleteAccountScreen(
                    needsPassword: needsPassword, onDelete: onDelete),
              ),
            ),
            child: const Text('home'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester) async {
    final button = find.byType(FilledButton);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('nothing is deleted without a password and a second yes',
      (tester) async {
    final calls = <String?>[];
    await open(tester, onDelete: (password) async => calls.add(password));
    await press(tester);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.enterText(find.byType(TextField), 'secret123');
    await press(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);

    await press(tester);
    await tester.tap(find.text('Delete forever'));
    await tester.pumpAndSettle();
    expect(calls, ['secret123']);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Your account was deleted.'), findsOneWidget);
  });

  testWidgets('a wrong password is explained and can be tried again',
      (tester) async {
    await open(tester,
        onDelete: (_) async =>
            throw FirebaseAuthException(code: 'invalid-credential'));
    await tester.enterText(find.byType(TextField), 'wrong');
    await press(tester);
    await tester.tap(find.text('Delete forever'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect password.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
        isTrue);
  });

  testWidgets('Google accounts are not asked for a password, in Georgian',
      (tester) async {
    final calls = <String?>[];
    await open(tester,
        language: 'ka',
        needsPassword: false,
        onDelete: (password) async => calls.add(password));
    expect(find.byType(TextField), findsNothing);
    await press(tester);
    await tester.tap(find.text('სამუდამოდ წაშლა'));
    await tester.pumpAndSettle();
    expect(calls, [null]);
    expect(tester.takeException(), isNull);
  });
}
