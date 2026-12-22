import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';
import 'login.dart' show reauthenticate;
import 'notification_service.dart';

const _deleteEndpoint =
    'https://us-central1-opportunet-bd7b8.cloudfunctions.net/deleteAccount';

/// Whether [user] confirms with a password; otherwise with Google.
bool confirmsWithPassword(User user) =>
    user.providerData.any((info) => info.providerId == 'password');

/// Confirms who the student is, then has the backend delete the account and
/// everything in it (functions/delete-account.js). Throws when it did not
/// finish; pressing the button again continues where it stopped.
Future<void> deleteAccount(String? password) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  await reauthenticate(user, password: password);
  // A new token: the backend checks that the sign-in is minutes old.
  final token = await user.getIdToken(true);
  try {
    final response = await http.post(
      Uri.parse(_deleteEndpoint),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(minutes: 2));
    if (response.statusCode != 200) {
      throw StateError('Account deletion answered ${response.statusCode}');
    }
  } catch (_) {
    // The answer can get lost after the backend finished.
    if (!await _alreadyDeleted(user)) rethrow;
  }
  try {
    await NotificationService.instance.signOut();
  } catch (_) {
    await FirebaseAuth.instance.signOut();
  }
}

Future<bool> _alreadyDeleted(User user) async {
  try {
    await user.reload();
    return false;
  } on FirebaseAuthException catch (e) {
    return e.code == 'user-not-found' || e.code == 'user-token-expired';
  } catch (_) {
    return false;
  }
}

class DeleteAccountScreen extends StatefulWidget {
  final bool needsPassword;

  /// Replaced in tests.
  final Future<void> Function(String? password) onDelete;

  const DeleteAccountScreen({
    super.key,
    required this.needsPassword,
    this.onDelete = deleteAccount,
  });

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
        'wrong-password' || 'invalid-credential' => widget.needsPassword
            ? l10n.wrongPassword
            : l10n.googleCouldNotFinish,
        'user-mismatch' => l10n.deleteAccountOtherGoogle,
        'too-many-requests' => l10n.tooManyAttempts,
        'network-request-failed' => l10n.checkInternet,
        'popup-closed-by-user' ||
        'cancelled-popup-request' =>
          l10n.googleCancelled,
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
                    Text(context.l10n.deleteAccountGoogle),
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
