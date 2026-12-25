import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'delete_account.dart';
import 'guest.dart';
import 'notification_service.dart';
import 'login.dart';
import 'main.dart';
import 'app_ui.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final _users = FirebaseAuth.instance.userChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _users,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppLogo(height: 80),
                  SizedBox(height: 20),
                  CircularProgressIndicator(),
                ],
              ),
            ),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return ValueListenableBuilder<bool>(
            valueListenable: browsingAsGuest,
            builder: (context, guest, _) =>
                guest ? const GuestHomeScreen() : const LoginScreen(),
          );
        }
        if (user.emailVerified) return HomeScreen(key: ValueKey(user.uid));
        return _CheckProfile(key: ValueKey(user.uid), user: user);
      },
    );
  }
}

/// The screen for an account that has not confirmed its email, with [check]
/// in place of the Firebase lookup.
@visibleForTesting
Widget checkProfileScreen(
        User user, Future<bool> Function({bool refresh}) check) =>
    _CheckProfile(key: ValueKey(user.uid), user: user, check: check);

class _CheckProfile extends StatefulWidget {
  const _CheckProfile({required super.key, required this.user, this.check});
  final User user;

  /// Replaced in tests.
  final Future<bool> Function({bool refresh})? check;

  @override
  State<_CheckProfile> createState() => _CheckProfileState();
}

class _CheckProfileState extends State<_CheckProfile> {
  late Future<bool> _allowed = _run();

  Future<bool> _run({bool refresh = false}) =>
      (widget.check ?? _check)(refresh: refresh);
  bool _sending = false;

  /// Sends the confirmation email again. Without this a student who lost
  /// the first one has no way back into their account.
  Future<void> _resend() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    String message;
    try {
      await widget.user.sendEmailVerification();
      message = l10n.verificationSent;
    } on FirebaseAuthException catch (error) {
      message = error.code == 'too-many-requests'
          ? l10n.tooManyAttempts
          : l10n.checkInternet;
    } catch (_) {
      message = l10n.checkInternet;
    }
    if (!mounted) return;
    setState(() => _sending = false);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _check({bool refresh = false}) async {
    final user = widget.user;
    if (refresh) await user.reload();
    final current = FirebaseAuth.instance.currentUser;
    if (current == null || current.uid != user.uid) return false;
    if (current.emailVerified) return true;
    final profile = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    // Existing profiles without the flag predate mandatory verification.
    return profile.exists &&
        profile.data()?['requiresEmailVerification'] != true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _allowed,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.data == true) {
          return HomeScreen(key: ValueKey(widget.user.uid));
        }
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(snapshot.hasError
                    ? context.l10n.profileLoadFailed
                    : context.l10n.verifyEmailFirst),
                TextButton(
                  onPressed: () =>
                      setState(() => _allowed = _run(refresh: true)),
                  child: Text(context.l10n.tryAgain),
                ),
                // Also when the profile did not load: sending the email
                // does not need it, and a flaky connection must not leave
                // the student without a way to get a new one.
                TextButton(
                  onPressed: _sending ? null : _resend,
                  child: Text(context.l10n.resendVerification),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await NotificationService.instance.signOut();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.logoutFailed)),
                        );
                      }
                    }
                  },
                  child: Text(context.l10n.logOut),
                ),
                TextButton(
                  onPressed: () => openDeleteAccount(context),
                  child: Text(context.l10n.deleteAccount),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
