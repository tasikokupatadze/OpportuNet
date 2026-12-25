import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';
import 'notification_service.dart';

/// Confirms, then erases the signed-in user's account and signs them out.
Future<void> confirmDeleteAccount(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.deleteAccount),
      content: Text(l10n.deleteAccountBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.deleteAccount,
              style:
                  TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  try {
    await _deleteAccount(FirebaseAuth.instance.currentUser!);
    messenger.showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
  } catch (e) {
    debugPrint('Delete account failed: $e');
    if (e is! FirebaseAuthException || e.code != 'canceled') {
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteAccountFailed)));
    }
  } finally {
    navigator.pop();
  }
}

Future<void> _deleteAccount(User user) async {
  // Apple requires its sign-in to be revoked too, which takes a fresh code
  // from Apple's own sheet.
  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      user.providerData.any((info) => info.providerId == 'apple.com')) {
    final again = await user.reauthenticateWithProvider(AppleAuthProvider());
    final code = again.additionalUserInfo?.authorizationCode;
    try {
      if (code == null) throw StateError('Apple returned no code');
      await FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code);
    } catch (e) {
      // Still delete the account: the user can also remove the app from
      // their Apple ID settings.
      debugPrint('Apple token not revoked: $e');
    }
  }

  final token = await user.getIdToken();
  final response = await http.post(
    Uri.parse(
        'https://us-central1-opportunet-bd7b8.cloudfunctions.net/deleteAccount'),
    headers: {'Authorization': 'Bearer $token'},
  ).timeout(const Duration(minutes: 2)); // Trying again is safe.
  if (response.statusCode != 200) {
    throw StateError('deleteAccount returned ${response.statusCode}');
  }
  try {
    await NotificationService.instance.signOut();
  } catch (_) {
    // The account is gone either way; never leave it signed in here, or say
    // that deleting it failed.
    await FirebaseAuth.instance.signOut().catchError((Object e) {
      debugPrint('Sign-out after deletion failed: $e');
    });
  }
}
