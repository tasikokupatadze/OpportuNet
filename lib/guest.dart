import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';
import 'calendar.dart';
import 'home_feed.dart';
import 'main.dart' show AppSettingsTiles, HomeNavigationBar, SettingsCard;

/// Whether a signed-out visitor chose to look around without an account.
/// AuthGate shows [GuestHomeScreen] while it is true.
final browsingAsGuest = ValueNotifier<bool>(false);

/// Leaves guest browsing for the login screen, from any screen.
void leaveGuestForLogin(BuildContext context) {
  Navigator.of(context).popUntil((route) => route.isFirst);
  browsingAsGuest.value = false;
}

/// Tells a guest why an account is needed, with a way to get one.
Future<void> askGuestToLogIn(BuildContext context, String reason) async {
  final logIn = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: Text(reason),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(context.l10n.notNow),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(context.l10n.logInOrSignUp),
        ),
      ],
    ),
  );
  if (logIn == true && context.mounted) leaveGuestForLogin(context);
}

/// The app without an account: opportunities, roadmaps, schools and the
/// calendar work; the other tabs explain what an account is for.
class GuestHomeScreen extends StatefulWidget {
  const GuestHomeScreen({super.key, this.feed = const HomeFeed()});

  /// Replaced in tests.
  final Widget feed;

  @override
  State<GuestHomeScreen> createState() => _GuestHomeScreenState();
}

class _GuestHomeScreenState extends State<GuestHomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _selectedIndex == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _selectedIndex = 0);
        },
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: IconButton(
              tooltip: context.l10n.academicCalendar,
              icon: Icon(Icons.calendar_month_outlined, color: context.accent),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CalendarScreen()),
              ),
            ),
            actions: [
              IconButton(
                tooltip: context.l10n.logInOrSignUp,
                icon: Icon(Icons.login_rounded, color: context.accent),
                onPressed: () => leaveGuestForLogin(context),
              ),
            ],
            title: const AppLogo(height: 60),
            centerTitle: true,
          ),
          body: SafeArea(
            top: false,
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                widget.feed,
                _LogInPrompt(
                    icon: Icons.forum_outlined,
                    reason: context.l10n.guestCommunity),
                _LogInPrompt(
                    icon: Icons.auto_awesome_outlined,
                    reason: context.l10n.guestAskAi),
                _LogInPrompt(
                  icon: Icons.person_outline_rounded,
                  reason: context.l10n.guestProfile,
                  below: const SettingsCard(children: [AppSettingsTiles()]),
                ),
              ],
            ),
          ),
          bottomNavigationBar: HomeNavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
          ),
        ),
      );
}

class _LogInPrompt extends StatelessWidget {
  const _LogInPrompt({required this.icon, required this.reason, this.below});

  final IconData icon;
  final String reason;
  final Widget? below;

  @override
  Widget build(BuildContext context) => ContentWidth(
        maxWidth: 480,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
          children: [
            Icon(icon, size: 48, color: context.accent),
            const SizedBox(height: 16),
            Text(reason,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            Center(
              child: FilledButton(
                onPressed: () => leaveGuestForLogin(context),
                child: Text(context.l10n.logInOrSignUp),
              ),
            ),
            if (below != null) ...[const SizedBox(height: 32), below!],
          ],
        ),
      );
}
