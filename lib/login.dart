import 'app_ui.dart';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'guest.dart';
import 'signup.dart';
import 'resetpass.dart';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

AuthCredential? pendingGoogleCredential;
Future<void>? _googleSignInInitialization;

Future<UserCredential?> signInWithGoogleWeb() async {
  try {
    final provider = GoogleAuthProvider();
    final userCredential = await FirebaseAuth.instance.signInWithPopup(
      provider,
    );

    final user = userCredential.user;
    if (user != null) {
      await createUserDoc(user);
    }

    return userCredential;
  } catch (e) {
    return null;
  }
}

Future<void> createUserDoc(User user, {String? name, String? surname}) async {
  final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

  final snapshot = await userRef.get();

  if (!snapshot.exists) {
    final displayName = user.displayName ?? '';
    final nameParts = displayName.trim().split(RegExp(r'\s+'));

    await userRef.set({
      'name': name ?? (nameParts.isNotEmpty ? nameParts.first : ''),
      'surname':
          surname ?? (nameParts.length > 1 ? nameParts.skip(1).join(' ') : ''),
      'role': 'user',
      if (!user.emailVerified &&
          user.providerData.any((info) => info.providerId == 'password'))
        'requiresEmailVerification': true,
      'aboutMe': '',
      'profileImage': '',
      'age': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

Future<void> linkGoogle() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  if (kIsWeb) {
    await user.linkWithPopup(GoogleAuthProvider());
    return;
  }

  final credential = await _nativeGoogleCredential();
  if (credential == null) {
    await user.linkWithProvider(GoogleAuthProvider());
    return;
  }
  await user.linkWithCredential(credential);
}

/// Gets a Google credential from the native Android/iOS account picker.
///
/// Returns null when the device can't show it (for example an Android
/// device or emulator without Google Play services), so callers can fall
/// back to Firebase's browser-based Google sign-in.
Future<AuthCredential?> _nativeGoogleCredential() async {
  try {
    await handleNativeGoogleSignInInitialization();
    final googleUser = await GoogleSignIn.instance.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'google-id-token-missing',
        message: 'Google did not return an ID token.',
      );
    }
    return GoogleAuthProvider.credential(idToken: idToken);
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.providerConfigurationError ||
        e.code == GoogleSignInExceptionCode.uiUnavailable) {
      debugPrint(
          'Native Google sign-in unavailable (${e.description}); using browser flow.');
      return null;
    }
    rethrow;
  }
}

/// Asks [user] to prove who they are again before a sensitive step: with
/// [password] when given, otherwise with their Google account.
Future<void> reauthenticate(User user, {String? password}) async {
  if (password != null) {
    await user.reauthenticateWithCredential(EmailAuthProvider.credential(
      email: user.email ?? '',
      password: password,
    ));
    return;
  }
  if (kIsWeb) {
    await user.reauthenticateWithPopup(GoogleAuthProvider());
    return;
  }
  final credential = await _nativeGoogleCredential();
  if (credential == null) {
    await user.reauthenticateWithProvider(GoogleAuthProvider());
  } else {
    await user.reauthenticateWithCredential(credential);
  }
}

Future<UserCredential?> signInWithEmailAutoLink(
  String email,
  String password,
) async {
  try {
    final userCredential = await FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);

    final user = userCredential.user;

    if (user != null) {
      await createUserDoc(user);

      if (pendingGoogleCredential != null) {
        await user.linkWithCredential(pendingGoogleCredential!);
        pendingGoogleCredential = null;
      }
    }

    return userCredential;
  } on FirebaseAuthException {
    rethrow;
  }
}

Future<void> handleNativeGoogleSignInInitialization() async {
  await (_googleSignInInitialization ??= GoogleSignIn.instance.initialize(
    serverClientId:
        '150055874798-uh56m7jqp34l662qqie29u3rpev8n32k.apps.googleusercontent.com',
  ));
}

Future<UserCredential?> handleGoogleAutoLink() async {
  try {
    late UserCredential userCredential;

    if (kIsWeb) {
      userCredential = await FirebaseAuth.instance.signInWithPopup(
        GoogleAuthProvider(),
      );
    } else {
      final credential = await _nativeGoogleCredential();
      userCredential = credential == null
          ? await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider())
          : await FirebaseAuth.instance.signInWithCredential(credential);
    }

    final user = userCredential.user;
    if (user != null) {
      await createUserDoc(user);
    }

    return userCredential;
  } on FirebaseAuthException catch (e) {
    if (e.code == 'account-exists-with-different-credential') {
      pendingGoogleCredential = e.credential;

      throw FirebaseAuthException(
        code: 'need-email-login',
        message: 'Please login with email/password first to link Google',
      );
    }

    rethrow;
  }
}

/// Apple's own sheet on iOS; also creates the profile on first sign-in.
Future<void> signInWithApple() async {
  final credential = await FirebaseAuth.instance.signInWithProvider(
    AppleAuthProvider()
      ..addScope('email')
      ..addScope('name'),
  );
  final user = credential.user;
  if (user != null) await createUserDoc(user);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isPswrdHidden = true;
  bool _isSigningIn = false;
  bool _isGoogleSigningIn = false;
  bool _isAppleSigningIn = false;
  bool get _isBusy => _isSigningIn || _isGoogleSigningIn || _isAppleSigningIn;

  final TextEditingController loginemailctrl = TextEditingController();
  final TextEditingController loginpswrdctrl = TextEditingController();

  @override
  void dispose() {
    loginemailctrl.dispose();
    loginpswrdctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 48,
        elevation: 0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Image.asset(
          'assets/opportunet1.png',
          height: 42,
          fit: BoxFit.contain,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 29),
                  // EMAIL
                  TextField(
                    controller: loginemailctrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: context.l10n.email,
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: context.accent,
                      ),
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: brandBlue, width: 2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // PASSWORD
                  TextField(
                    controller: loginpswrdctrl,
                    obscureText: _isPswrdHidden,
                    decoration: InputDecoration(
                      labelText: context.l10n.password,
                      prefixIcon: Icon(
                        Icons.lock_outline,
                        color: context.accent,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isPswrdHidden
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _isPswrdHidden = !_isPswrdHidden;
                          });
                        },
                      ),
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: brandBlue, width: 2),
                      ),
                    ),
                  ),

                  // FORGOT PASSWORD
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isBusy
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ResetPassScreen(),
                                ),
                              );
                            },
                      child: Text(
                        context.l10n.forgotPassword,
                        style: TextStyle(
                          color: context.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // LOGIN BUTTON
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isBusy
                          ? null
                          : () async {
                              if (loginemailctrl.text.trim().isEmpty ||
                                  loginpswrdctrl.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(context.l10n.fillAllFields),
                                  ),
                                );
                                return;
                              }

                              setState(() => _isSigningIn = true);
                              try {
                                final email = loginemailctrl.text.trim();
                                final password = loginpswrdctrl.text;

                                await signInWithEmailAutoLink(email, password);
                              } on FirebaseAuthException catch (e) {
                                if (!context.mounted) return;
                                String message;

                                switch (e.code) {
                                  case 'user-not-found':
                                  case 'invalid-credential':
                                    message = context.l10n.wrongEmailOrPassword;
                                    break;
                                  case 'wrong-password':
                                    message = context.l10n.wrongPassword;
                                    break;
                                  case 'invalid-email':
                                    message = context.l10n.invalidEmail;
                                    break;
                                  case 'too-many-requests':
                                    message = context.l10n.tooManyAttempts;
                                    break;
                                  case 'need-email-login':
                                    message = context.l10n.emailLoginFirst;
                                    break;
                                  default:
                                    message = context.l10n.loginFailed;
                                }

                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(message)),
                                );
                              } catch (e) {
                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      context.l10n.somethingWentWrong,
                                    ),
                                  ),
                                );
                              } finally {
                                if (mounted) {
                                  setState(() => _isSigningIn = false);
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandBlue,
                        foregroundColor: brandInk,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSigningIn
                          ? const BusyIndicator()
                          : Text(
                              context.l10n.logIn,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // OR DIVIDER
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: Colors.grey.withValues(alpha: 0.4),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          context.l10n.or,
                          style: TextStyle(
                            color: context.isDark
                                ? Theme.of(context).colorScheme.onSurfaceVariant
                                : Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: Colors.grey.withValues(alpha: 0.4),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // APPLE SIGN-IN
                  if (!kIsWeb &&
                      defaultTargetPlatform == TargetPlatform.iOS) ...[
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _isBusy
                            ? null
                            : () async {
                                setState(() => _isAppleSigningIn = true);
                                try {
                                  await signInWithApple();
                                } catch (e) {
                                  debugPrint('APPLE SIGN-IN: $e');
                                  if (!context.mounted ||
                                      e is FirebaseAuthException &&
                                          e.code == 'canceled') {
                                    return;
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                      e is FirebaseAuthException &&
                                              e.code ==
                                                  'account-exists-with-different-credential'
                                          ? context.l10n.appleEmailInUse
                                          : context.l10n.appleFailed,
                                    )),
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() => _isAppleSigningIn = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.apple, size: 24),
                        label: _isAppleSigningIn
                            ? const BusyIndicator()
                            : Text(context.l10n.continueWithApple),
                        // Apple allows its button in black or white only.
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                          foregroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.black
                                  : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // GOOGLE SIGN-IN
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () async {
                              setState(() => _isGoogleSigningIn = true);
                              try {
                                await handleGoogleAutoLink();
                              } on FirebaseAuthException catch (e) {
                                debugPrint(
                                  'GOOGLE AUTH: ${e.code}: ${e.message}',
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      e.code == 'need-email-login'
                                          ? context.l10n.linkGoogleNeedsEmail
                                          : context.l10n
                                              .googleCouldNotFinishCode(e.code),
                                    ),
                                  ),
                                );
                              } on GoogleSignInException catch (e) {
                                debugPrint(
                                  'GOOGLE SIGN-IN: ${e.code.name}: ${e.description} ${e.details ?? ''}',
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 8),
                                    content: Text(
                                      e.code ==
                                              GoogleSignInExceptionCode.canceled
                                          ? context.l10n.googleCancelled
                                          : context.l10n.googleFailed(
                                              e.code.name,
                                              e.description ?? 'unknown error',
                                            ),
                                    ),
                                  ),
                                );
                              } catch (e, stack) {
                                debugPrint('GOOGLE SIGN-IN ERROR: $e\n$stack');
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      context.l10n.googleCouldNotFinish,
                                    ),
                                  ),
                                );
                              } finally {
                                if (mounted) {
                                  setState(() => _isGoogleSigningIn = false);
                                }
                              }
                            },
                      icon: Image.asset("assets/google.webp", height: 22),
                      label: _isGoogleSigningIn
                          ? const BusyIndicator()
                          : Text(context.l10n.continueWithGoogle),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.accent,
                        side: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Center(
                    child: LegalText(prefix: context.l10n.continueAgreePrefix),
                  ),

                  const SizedBox(height: 12),

                  // GUEST
                  TextButton(
                    onPressed:
                        _isBusy ? null : () => browsingAsGuest.value = true,
                    child: Text(
                      context.l10n.continueWithoutAccount,
                      style: TextStyle(
                        color: context.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // SIGN-UP
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(context.l10n.noAccount),
                        TextButton(
                          onPressed: _isBusy
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const SignUpScreen(),
                                    ),
                                  );
                                },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            minimumSize: const Size(48, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          child: Text(
                            context.l10n.signUp,
                            style: TextStyle(
                              color: context.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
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
