import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';
import 'package:opportunet/delete_account.dart';
import 'package:opportunet/main.dart';

void main() {
  group('deleteAccount', deleteAccountLogicTests);

  Future<void> open(
    WidgetTester tester, {
    required Future<void> Function(String? password) onDelete,
    DeleteConfirmation confirmation = DeleteConfirmation.password,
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
                    confirmation: confirmation, onDelete: onDelete),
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
        confirmation: DeleteConfirmation.google,
        onDelete: (password) async => calls.add(password));
    expect(find.byType(TextField), findsNothing);
    await press(tester);
    await tester.tap(find.text('სამუდამოდ წაშლა'));
    await tester.pumpAndSettle();
    expect(calls, [null]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Apple accounts confirm with Apple, and a cancel is explained',
      (tester) async {
    await open(tester,
        confirmation: DeleteConfirmation.apple,
        onDelete: (password) async {
          expect(password, isNull);
          throw FirebaseAuthException(code: 'canceled');
        });
    expect(find.byType(TextField), findsNothing);
    expect(find.text("You'll confirm with your Apple ID."), findsOneWidget);
    await press(tester);
    await tester.tap(find.text('Delete forever'));
    await tester.pumpAndSettle();
    expect(find.text('Apple sign-in was cancelled.'), findsOneWidget);
  });
}

/// A user signed in with the given providers.
class _ProviderUser implements User {
  _ProviderUser(this.providers);

  final List<String> providers;

  @override
  List<UserInfo> get providerData => [for (final id in providers) _Info(id)];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Info implements UserInfo {
  _Info(this.providerId);

  @override
  final String providerId;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Just enough of a signed-in Firebase user for [deleteAccount].
class _FakeUser implements User {
  _FakeUser({this.reloadError});

  final FirebaseAuthException? reloadError;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'token';

  @override
  Future<void> reload() async {
    if (reloadError != null) throw reloadError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _noConfirm(User user, {String? password}) async {}

void deleteAccountLogicTests() {
  final failing = MockClient((_) async => http.Response('', 500));

  test('Apple accounts confirm with Apple even when they have a password',
      () {
    expect(confirmationFor(_ProviderUser(['password', 'apple.com'])),
        DeleteConfirmation.apple);
    expect(confirmationFor(_ProviderUser(['password', 'google.com'])),
        DeleteConfirmation.password);
    expect(confirmationFor(_ProviderUser(['google.com'])),
        DeleteConfirmation.google);
  });

  test('with nobody signed in, deleting fails instead of claiming success',
      () async {
    var posted = false;
    await expectLater(
      deleteAccount(
        'pw',
        currentUser: () => null,
        confirm: _noConfirm,
        client: MockClient((_) async {
          posted = true;
          return http.Response('', 200);
        }),
      ),
      throwsStateError,
    );
    expect(posted, isFalse);
  });

  test('an expired session after a failed request is not taken as deleted',
      () async {
    var signedOut = false;
    await expectLater(
      deleteAccount(
        'pw',
        currentUser: () => _FakeUser(
            reloadError: FirebaseAuthException(code: 'user-token-expired')),
        confirm: _noConfirm,
        client: failing,
        signOut: () async => signedOut = true,
      ),
      throwsStateError,
    );
    expect(signedOut, isFalse);
  });

  test('an account the backend already removed counts as deleted', () async {
    var signedOut = false;
    await deleteAccount(
      'pw',
      currentUser: () =>
          _FakeUser(reloadError: FirebaseAuthException(code: 'user-not-found')),
      confirm: _noConfirm,
      client: failing,
      signOut: () async => signedOut = true,
    );
    expect(signedOut, isTrue);
  });
}
