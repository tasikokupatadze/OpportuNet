import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';
import 'home_feed.dart'
    show daysUntil, kCategoryField, opportunityDeadline, sponsoredUntil;
import 'saved_opportunities.dart' show kIdField;

// Listings an organizer pays to promote. The team sets `sponsoredUntil`, the
// last paid day, in the Firebase console; firestore.rules refuses it from the
// app. The alerts are sent by sendSponsoredAlert in notification-functions/.

/// Paid listings shown above the others at the same time.
const kSponsoredSlots = 2;

/// Alerts use a student's age and interests for advertising, so they need
/// consent, which a child can give from this age in Georgia. The same limit
/// is in notification-functions/sponsored-alert.js.
const kSponsoredAlertsMinAge = 16;

/// Whether [data] is being promoted today. A listing that has closed is not.
bool isSponsored(Map<String, dynamic> data, {DateTime? now}) {
  final until = sponsoredUntil(data);
  if (until == null || daysUntil(until, now: now) < 0) return false;
  final deadline = opportunityDeadline(data);
  return deadline == null || daysUntil(deadline, now: now) >= 0;
}

/// [items] with up to [kSponsoredSlots] sponsored listings moved to the top.
/// When more are running they take turns, one step a day.
List<Map<String, dynamic>> sponsoredFirst(
  List<Map<String, dynamic>> items, {
  DateTime? now,
}) {
  now ??= DateTime.now();
  String key(Map<String, dynamic> data) =>
      "${data[kCategoryField]}/${data[kIdField]}";
  final paid = items.where((data) => isSponsored(data, now: now)).toList()
    ..sort((a, b) => key(a).compareTo(key(b)));
  if (paid.isEmpty) return items;

  final day = DateTime.utc(now.year, now.month, now.day)
          .millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final top = [
    for (var i = 0; i < paid.length && i < kSponsoredSlots; i++)
      paid[(day + i) % paid.length],
  ];
  return [...top, ...items.where((data) => !top.contains(data))];
}

class SponsoredLabel extends StatelessWidget {
  const SponsoredLabel({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: brandGold,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          context.l10n.sponsored,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: brandInk,
          ),
        ),
      );
}

/// On a sponsored listing's page: why the student sees it, and a way to
/// report it. Apple requires both of apps that show ads.
class SponsoredNotice extends StatelessWidget {
  const SponsoredNotice({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SponsoredLabel(),
          const SizedBox(height: 6),
          Text(
            context.l10n.sponsoredNotice,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: openSupport,
            child: Text(context.l10n.reportProblem),
          ),
        ],
      );
}

/// The student's choice to get sponsored alerts: off until they turn it on.
class SponsoredAlertsSwitch extends StatefulWidget {
  final String uid;
  const SponsoredAlertsSwitch({super.key, required this.uid});

  @override
  State<SponsoredAlertsSwitch> createState() => _SponsoredAlertsSwitchState();
}

class _SponsoredAlertsSwitchState extends State<SponsoredAlertsSwitch> {
  late final _profile =
      FirebaseFirestore.instance.collection('users').doc(widget.uid);
  late final _changes = _profile.snapshots();

  Future<void> _set(bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.checkConnection;
    if (FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
    try {
      await _profile.update({'sponsoredAlerts': on});
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _changes,
        builder: (context, snap) {
          final profile = snap.data?.data();
          if (profile == null) return const SizedBox.shrink();
          return SponsoredAlertsTile(
            age: int.tryParse('${profile['age'] ?? ''}'.trim()),
            on: profile['sponsoredAlerts'] == true,
            onChanged: _set,
          );
        },
      );
}

class SponsoredAlertsTile extends StatelessWidget {
  final int? age;
  final bool on;
  final ValueChanged<bool> onChanged;

  const SponsoredAlertsTile({
    super.key,
    required this.age,
    required this.on,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final oldEnough = (age ?? 0) >= kSponsoredAlertsMinAge;
    return Card(
      margin: EdgeInsets.zero,
      child: SwitchListTile(
        title: Text(context.l10n.sponsoredAlertsTitle),
        subtitle: Text(oldEnough
            ? context.l10n.sponsoredAlertsBody
            : context.l10n.sponsoredAlertsAge),
        value: oldEnough && on,
        onChanged: oldEnough ? onChanged : null,
      ),
    );
  }
}
