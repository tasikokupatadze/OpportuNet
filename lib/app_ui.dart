import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/app_localizations.dart';

export 'l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  /// "ka" or "en": the language the app is showing. Firebase Auth emails
  /// (verification, password reset) are sent in this language.
  String get appLanguageCode =>
      Localizations.localeOf(this).languageCode == 'ka' ? 'ka' : 'en';
}

/// Community post categories are stored in English; this only changes the label.
String postCategoryLabel(BuildContext context, String name) =>
    switch (name.toLowerCase()) {
      "all" => context.l10n.all,
      "math" => context.l10n.catMath,
      "coding" => context.l10n.catCoding,
      "arts" => context.l10n.catArts,
      "languages" => context.l10n.catLanguages,
      "career" => context.l10n.catCareer,
      "general" => context.l10n.catGeneral,
      _ => name,
    };

const brandBlue = Color(0xff84d6fe);
const brandInk = Color(0xff17394e);
// Icon/accent blue. Use brandInk or colorScheme roles for text: brandBlue is too
// light to read as text on white.
const brandBlueDark = Color(0xff2b88b4);
// Theme seed; also the readable accent on light backgrounds.
const brandDeep = Color(0xff17658b);
// The logo's tassel. As an icon or text color, dark mode only (saved items,
// unread counts); as a background under brandInk it works in both modes.
const brandGold = Color(0xfff5bd55);

const _navyPage = Color(0xff0e1b26);
const _navyBar = Color(0xff13232f);
const _navyCard = Color(0xff172936);
const _navyBanner = Color(0xff1c4a63);
const _navyText = Color(0xffeaf3f8);

/// Brand colors that need a different shade on dark backgrounds.
extension BrandColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Icons, links and small highlights.
  Color get accent => isDark ? brandBlue : brandBlueDark;

  /// Bookmarks that are on.
  Color get savedColor => isDark ? brandGold : brandBlueDark;

  /// Text of a delete action.
  Color get danger => isDark ? Theme.of(this).colorScheme.error : Colors.red;

  /// The large header panels.
  Gradient get bannerGradient => LinearGradient(
        colors: isDark
            ? const [_navyBanner, _navyBanner]
            : const [brandBlue, Color(0xffb6ebff)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
  Color get onBanner => isDark ? _navyText : brandInk;
}

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  var scheme = ColorScheme.fromSeed(
    seedColor: brandDeep,
    brightness: brightness,
  );
  if (dark) {
    // Navy from the logo's ink. Each surface is lighter than the one below it:
    // page, bars, cards, menus, inputs.
    scheme = scheme.copyWith(
      primary: brandBlue,
      onPrimary: brandInk,
      primaryContainer: _navyBanner,
      onPrimaryContainer: _navyText,
      secondaryContainer: const Color(0xff234a60),
      onSecondaryContainer: _navyText,
      tertiary: brandGold,
      onTertiary: brandInk,
      surface: _navyCard,
      onSurface: _navyText,
      onSurfaceVariant: const Color(0xffa9bdc9),
      surfaceContainerLowest: _navyPage,
      surfaceContainerLow: _navyCard,
      surfaceContainer: const Color(0xff1b303e),
      surfaceContainerHigh: const Color(0xff1e3442),
      surfaceContainerHighest: const Color(0xff213746),
      outline: const Color(0xff6f8797),
      outlineVariant: const Color(0xff2a4252),
      error: const Color(0xffff9d92),
      onError: const Color(0xff4a2529),
      errorContainer: const Color(0xff4a2529),
      onErrorContainer: const Color(0xffffb9b0),
      inverseSurface: _navyText,
      onInverseSurface: brandInk,
      inversePrimary: brandDeep,
    );
  }
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? _navyPage : const Color(0xfff4f9fc),
    appBarTheme: AppBarTheme(backgroundColor: dark ? _navyBar : scheme.surface),
    navigationBarTheme:
        NavigationBarThemeData(backgroundColor: dark ? _navyBar : null),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: brandBlue,
        foregroundColor: brandInk,
        minimumSize: const Size(48, 48),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandBlue,
      foregroundColor: brandInk,
    ),
  );
}

class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const ContentWidth({super.key, required this.child, this.maxWidth = 1100});
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

class BusyIndicator extends StatelessWidget {
  const BusyIndicator({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
            strokeWidth: 2, color: context.isDark ? brandBlue : brandInk),
      );
}

class LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const LoadError({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n.tryAgain),
              ),
            ],
          ),
        ),
      );
}

class AppLogo extends StatelessWidget {
  final double height;
  const AppLogo({super.key, this.height = 55});
  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/opportunet1.png',
        height: height,
        fit: BoxFit.contain,
        semanticLabel: 'OpportuNet',
      );
}

/// Shown while the app finds out who is signed in. Looks like the native splash
/// (white, logo 150 wide in the centre), so nothing jumps when it takes over.
class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(child: AppLogo(height: 30.5)),
            Align(
              alignment: Alignment(0, 0.3),
              child: CircularProgressIndicator(color: brandBlueDark),
            ),
          ],
        ),
      );
}

final termsUri = Uri.parse(
    'https://docs.google.com/document/d/1mnCgKafSmjXpOZLhBrfHs9Dq5bXT9bx06oZ_BBjXV6k/edit?usp=sharing');
final privacyUri = Uri.parse(
    'https://docs.google.com/document/d/1ZVM54y9rXpq_vEWOW-5cO6KEZH0koECwn-ivQEDhuaw/edit?usp=sharing');

final supportUri =
    Uri.parse('https://opportunet-henna.vercel.app/support.html');

/// Opens the page with our contact email and answers to common questions.
void openSupport() =>
    launchUrl(supportUri, mode: LaunchMode.externalApplication);

/// "[prefix] Terms and Privacy Policy", with both names opening the document.
class LegalText extends StatefulWidget {
  final String prefix;
  const LegalText({super.key, required this.prefix});

  @override
  State<LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<LegalText> {
  final _terms = _opens(termsUri);
  final _privacy = _opens(privacyUri);

  static TapGestureRecognizer _opens(Uri uri) => TapGestureRecognizer()
    ..onTap = () => launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  TextSpan _link(String text, TapGestureRecognizer recognizer) => TextSpan(
        text: text,
        style: TextStyle(
          color: context.accent,
          fontWeight: FontWeight.bold,
        ),
        recognizer: recognizer,
      );

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 13),
          children: [
            TextSpan(text: widget.prefix),
            _link(context.l10n.terms, _terms),
            TextSpan(text: context.l10n.and),
            _link(context.l10n.privacyPolicy, _privacy),
          ],
        ),
      );
}

/// Shows [body] with the legal links until it is accepted, then remembers that
/// under [key]. Returns whether it is accepted.
Future<bool> askOnce(
  BuildContext context, {
  required String key,
  required String title,
  required String body,
  required String accept,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(key) ?? false) return true;
  if (!context.mounted) return false;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(body),
          const SizedBox(height: 12),
          const LegalText(prefix: ''),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.notNow),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(accept),
        ),
      ],
    ),
  );
  if (accepted != true) return false;
  await prefs.setBool(key, true);
  return true;
}
