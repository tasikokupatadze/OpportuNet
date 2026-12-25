import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';
import 'login.dart' show reauthenticate;
import 'notification_service.dart';

const _deleteEndpoint =
    'https://us-central1-opportunet-bd7b8.cloudfunctions.net/deleteAccount';

/// How a student proves who they are before their account is deleted.
enum DeleteConfirmation { apple, password, google }

/// Apple first: App Review requires revoking the app's Apple sign-in, which
/// takes a fresh code from Apple's own sheet.
DeleteConfirmation confirmationFor(User user) {
  bool uses(String provider) =>
      user.providerData.any((info) => info.providerId == provider);
  if (uses('apple.com')) return DeleteConfirmation.apple;
  if (uses('password')) return DeleteConfirmation.password;
  return DeleteConfirmation.google;
}

/// Opens [DeleteAccountScreen] for the signed-in student.
void openDeleteAccount(BuildContext context) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          DeleteAccountScreen(confirmation: confirmationFor(user)),
    ),
  );
}

/// Proves who [user] is again: with Apple when they use it, otherwise with
/// [password] or Google (see [reauthenticate]).
///
/// For Apple it also revokes the app's Apple sign-in. That needs the user
/// signed in, so it runs before the backend deletes the account; if the
/// deletion then fails, the account keeps its Apple provider and signing in
/// again asks Apple for a new authorization.
Future<void> confirmIdentity(User user, {String? password}) async {
  if (confirmationFor(user) != DeleteConfirmation.apple) {
    return reauthenticate(user, password: password);
  }
  final again = kIsWeb
      ? await user.reauthenticateWithPopup(AppleAuthProvider())
      : await user.reauthenticateWithProvider(AppleAuthProvider());
  // Only Apple's own sheet on iPhone and iPad returns one.
  final code = again.additionalUserInfo?.authorizationCode;
  if (code == null) {
    debugPrint('Apple sign-in not revoked: Apple returned no code');
    return;
  }
  try {
    await FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code);
  } catch (e) {
    // Still delete the account: the student can also remove the app in
    // their Apple ID settings.
    debugPrint('Apple sign-in not revoked: ${e.runtimeType}');
  }
}

/// Confirms who the student is, then has the backend delete the account and
/// everything in it (functions/delete-account.js). Throws when it did not
/// finish; pressing the button again continues where it stopped.
///
/// The named arguments are replaced in tests.
Future<void> deleteAccount(
  String? password, {
  User? Function()? currentUser,
  Future<void> Function(User user, {String? password}) confirm =
      confirmIdentity,
  http.Client? client,
  Future<void> Function()? signOut,
}) async {
  final user = (currentUser ?? () => FirebaseAuth.instance.currentUser)();
  // Signed out elsewhere meanwhile: nothing was deleted, so never say it was.
  if (user == null) throw StateError('No signed-in user');
  await confirm(user, password: password);
  // A new token: the backend checks that the sign-in is minutes old.
  final token = await user.getIdToken(true);
  final web = client ?? http.Client();
  try {
    final response = await web.post(
      Uri.parse(_deleteEndpoint),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(minutes: 2));
    if (response.statusCode != 200) {
      throw StateError('Account deletion answered ${response.statusCode}');
    }
  } catch (_) {
    // The answer can get lost after the backend finished.
    if (!await _alreadyDeleted(user)) rethrow;
  } finally {
    if (client == null) web.close();
  }
  // The account is gone now: a failed sign-out must not be reported as a
  // failed deletion.
  try {
    await (signOut ?? NotificationService.instance.signOut)();
  } catch (_) {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('Sign-out after deletion failed: ${e.runtimeType}');
    }
  }
}

Future<bool> _alreadyDeleted(User user) async {
  try {
    await user.reload();
    return false;
  } on FirebaseAuthException catch (e) {
    // Only this code proves the account is gone. An expired or revoked
    // session (user-token-expired) can happen while it still exists.
    return e.code == 'user-not-found';
  } catch (_) {
    return false;
  }
}

class DeleteAccountScreen extends StatefulWidget {
  final DeleteConfirmation confirmation;

  /// Replaced in tests.
  final Future<void> Function(String? password) onDelete;

  const DeleteAccountScreen({
    super.key,
    required this.confirmation,
    this.onDelete = deleteAccount,
  });

  bool get needsPassword => confirmation == DeleteConfirmation.password;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  String _messageFor(Object error, AppLocalizations l10n) {
    if (error is GoogleSignInException) {
      return error.code == GoogleSignInExceptionCode.canceled
          ? l10n.googleCancelled
          : l10n.googleCouldNotFinish;
    }
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'wrong-password' || 'invalid-credential' => switch (
              widget.confirmation) {
            DeleteConfirmation.password => l10n.wrongPassword,
            DeleteConfirmation.apple => l10n.appleFailed,
            DeleteConfirmation.google => l10n.googleCouldNotFinish,
          },
        'canceled' || 'web-context-canceled'
            when widget.confirmation == DeleteConfirmation.apple =>
          l10n.appleCancelled,
        'user-mismatch' => widget.confirmation == DeleteConfirmation.apple
            ? l10n.appleFailed
            : l10n.deleteAccountOtherGoogle,
        'too-many-requests' => l10n.tooManyAttempts,
        'network-request-failed' => l10n.checkInternet,
        'popup-closed-by-user' ||
        'cancelled-popup-request' =>
          widget.confirmation == DeleteConfirmation.apple
              ? l10n.appleCancelled
              : l10n.googleCancelled,
        _ => l10n.deleteAccountFailed,
      };
    }
    return l10n.deleteAccountFailed;
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (widget.needsPassword && _password.text.isEmpty) {
      setState(() => _error = l10n.deleteAccountPassword);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountConfirmTitle),
        content: Text(l10n.deleteAccountConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: Text(l10n.deleteAccountButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onDelete(widget.needsPassword ? _password.text : null);
      navigator.popUntil((route) => route.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
    } catch (error) {
      debugPrint('Delete account failed: ${error.runtimeType}');
      if (mounted) setState(() => _error = _messageFor(error, l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Leaving half-way would hide whether it worked.
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(centerTitle: true, title: const AppLogo()),
        body: SafeArea(
          top: false,
          child: ContentWidth(
            maxWidth: 480,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.deleteAccount,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(context.l10n.deleteAccountBody),
                  const SizedBox(height: 20),
                  if (widget.needsPassword)
                    TextField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: context.l10n.password,
                        helperText: context.l10n.deleteAccountPassword,
                        helperMaxLines: 3,
                        border: const OutlineInputBorder(),
                      ),
                    )
                  else
                    Text(widget.confirmation == DeleteConfirmation.apple
                        ? context.l10n.deleteAccountApple
                        : context.l10n.deleteAccountGoogle),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child:
                          Text(_error!, style: TextStyle(color: colors.error)),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _delete,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                    ),
                    child: _busy
                        ? const BusyIndicator()
                        : Text(context.l10n.deleteAccount),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
