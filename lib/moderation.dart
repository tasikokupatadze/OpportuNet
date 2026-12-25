import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';
import 'userprofile.dart';

/// People the signed-in user has blocked. HomeScreen keeps this up to date.
final blockedUsers = ValueNotifier<Set<String>>({});

CollectionReference<Map<String, dynamic>> blockedUsersOf(String uid) =>
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('blockedUsers');

CollectionReference<Map<String, dynamic>> get _reports =>
    FirebaseFirestore.instance.collection('reports');

// Matched anywhere in a word, so endings and compounds are caught too.
const _blockedStems = [
  'fuck', 'bullshit', 'asshole', 'faggot', 'whore', //
  'ნაბიჭვარ', 'ჩათლახ', 'პიდარ', 'მუტელ', 'მოტყან', 'მოვტყან', 'მოგიტყან',
  'მოტყნ', 'ტყვნა', 'пизд', 'хуй', 'бляд',
];
// Matched only as whole words: they also appear inside harmless ones, such as
// ტრაკტორი (tractor) or ბოზბაში (a soup).
const _blockedWords = {
  'shit', 'shitty', 'bitch', 'bitches', 'cunt', 'cunts', 'slut', 'sluts', //
  'nigger', 'niggers', 'nigga', 'niggas', 'kys',
  'ყლე', 'ყლეო', 'ყლეები', 'ბოზი', 'ბოზო', 'ბოზები', 'ტრაკი', 'ტრაკო',
  'ტრაკში', 'კახპა', 'კახპაო', 'блять', 'сука', 'суки', 'ебать', 'ебаный',
};

/// Whether [text] has language that may not be posted.
// shortcut: checked in the app only, so misspellings and direct API calls get
// through and rely on reports; move it to a function if that gets abused.
bool hasBlockedLanguage(String text) => text
    .toLowerCase()
    .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
    .any((word) =>
        _blockedWords.contains(word) || _blockedStems.any(word.contains));

String _reasonLabel(BuildContext context, String reason) => switch (reason) {
      'spam' => context.l10n.reasonSpam,
      'harassment' => context.l10n.reasonHarassment,
      'inappropriate' => context.l10n.reasonInappropriate,
      'blocked' => context.l10n.reasonBlocked,
      _ => context.l10n.reasonOther,
    };

/// A dialog, not a snackbar: snackbars are hidden behind the comments sheet.
Future<void> _notice(NavigatorState navigator, String text) => showDialog(
      context: navigator.context,
      builder: (context) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );

/// Tells the user and returns true when [text] may not be posted.
bool rejectBlockedLanguage(BuildContext context, String text) {
  if (!hasBlockedLanguage(text)) return false;
  _notice(Navigator.of(context), context.l10n.contentNotAllowed);
  return true;
}

/// Shows the community rules before a student's first post or comment.
Future<bool> acceptsCommunityRules(BuildContext context, String uid) => askOnce(
      context,
      key: 'community_rules_$uid',
      title: context.l10n.communityRulesTitle,
      body: context.l10n.communityRulesBody,
      accept: context.l10n.agree,
    );

/// The report's id and fields must match the reports rules.
void _setReport(WriteBatch batch, String me, String path, String authorId,
        String reason) =>
    batch.set(_reports.doc('${me}_${path.replaceAll('/', '_')}'), {
      'path': path,
      'reportedUserId': authorId,
      'reporterId': me,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });

/// Asks why, then reports the post, comment or profile at [path].
Future<void> reportContent(
    BuildContext context, String path, String authorId) async {
  final me = FirebaseAuth.instance.currentUser?.uid;
  if (me == null) return;
  final navigator = Navigator.of(context);
  final l10n = context.l10n;
  final reason = await showDialog<String>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: Text(l10n.reportReasonTitle),
      children: [
        for (final reason in const [
          'spam',
          'harassment',
          'inappropriate',
          'other'
        ])
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(dialogContext, reason),
            child: Text(_reasonLabel(context, reason)),
          ),
      ],
    ),
  );
  if (reason == null) return;
  try {
    final batch = FirebaseFirestore.instance.batch();
    _setReport(batch, me, path, authorId, reason);
    await batch.commit();
    await _notice(navigator, l10n.reportSent);
  } catch (_) {
    await _notice(navigator, l10n.reportFailed);
  }
}

/// Confirms, then hides [authorId] everywhere and tells organizers about the
/// content at [path] that led to it. Returns whether the user was blocked.
Future<bool> blockUser(
    BuildContext context, String path, String authorId) async {
  final me = FirebaseAuth.instance.currentUser?.uid;
  if (me == null) return false;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.blockUser),
      content: Text(l10n.blockUserBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.block,
              style:
                  TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  try {
    final batch = FirebaseFirestore.instance.batch();
    batch.set(blockedUsersOf(me).doc(authorId),
        {'uid': authorId, 'createdAt': FieldValue.serverTimestamp()});
    _setReport(batch, me, path, authorId, 'blocked');
    await batch.commit();
    messenger.showSnackBar(SnackBar(content: Text(l10n.userBlocked)));
    return true;
  } catch (_) {
    await _notice(navigator, l10n.blockFailed);
    return false;
  }
}

/// Deletes a comment and keeps its post's comment count right.
Future<void> deleteCommentAt(DocumentReference comment) =>
    FirebaseFirestore.instance.runTransaction((transaction) async {
      final commentDoc = await transaction.get(comment);
      if (!commentDoc.exists) return;
      transaction.delete(comment);
      transaction.update(comment.parent.parent!, {
        'commentsCount': FieldValue.increment(-1),
      });
    });

String _fullName(Map<String, dynamic>? user) =>
    '${user?['name'] ?? ''} ${user?['surname'] ?? ''}'.trim();

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  Future<void> _unblock(BuildContext context, String uid) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      await blockedUsersOf(FirebaseAuth.instance.currentUser!.uid)
          .doc(uid)
          .delete();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.blockFailed)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(centerTitle: true, title: Text(context.l10n.blockedUsers)),
        body: ContentWidth(
          maxWidth: 760,
          child: ValueListenableBuilder<Set<String>>(
            valueListenable: blockedUsers,
            builder: (context, blocked, _) => blocked.isEmpty
                ? Center(child: Text(context.l10n.noBlockedUsers))
                : ListView(
                    children: [
                      for (final uid in blocked)
                        ListTile(
                          key: ValueKey(uid),
                          leading: const Icon(Icons.person_off_outlined),
                          title: _UserName(uid),
                          trailing: TextButton(
                            onPressed: () => _unblock(context, uid),
                            child: Text(context.l10n.unblock),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      );
}

/// Loads the name once, so other rows don't flicker when one is unblocked.
class _UserName extends StatefulWidget {
  final String uid;
  const _UserName(this.uid);

  @override
  State<_UserName> createState() => _UserNameState();
}

class _UserNameState extends State<_UserName> {
  late final _user =
      FirebaseFirestore.instance.collection('users').doc(widget.uid).get();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _user,
        builder: (context, snapshot) {
          final name = _fullName(snapshot.data?.data());
          return Text(name.isEmpty ? context.l10n.user : name);
        },
      );
}

/// Organizers' queue of reported posts, comments and profiles.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  /// Closes every report of the item at [path], after deleting it if [remove].
  Future<void> _resolve(BuildContext context, String path,
      {required bool remove}) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.somethingWentWrong;
    final db = FirebaseFirestore.instance;
    try {
      if (remove) {
        final item = db.doc(path);
        await (path.contains('/comments/')
            ? deleteCommentAt(item)
            : item.delete());
      }
      final reports = await _reports.where('path', isEqualTo: path).get();
      final batch = db.batch();
      for (final report in reports.docs) {
        batch.delete(report.reference);
      }
      await batch.commit();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(centerTitle: true, title: Text(context.l10n.reports)),
        body: ContentWidth(
          maxWidth: 760,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _reports.orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text(context.l10n.checkConnection));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return Center(child: Text(context.l10n.noReports));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, i) => _ReportCard(
                  key: ValueKey(docs[i].id),
                  report: docs[i].data(),
                  onResolve: _resolve,
                ),
              );
            },
          ),
        ),
      );
}

class _ReportCard extends StatefulWidget {
  final Map<String, dynamic> report;
  final Future<void> Function(BuildContext context, String path,
      {required bool remove}) onResolve;
  const _ReportCard({super.key, required this.report, required this.onResolve});

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  late final String _path = widget.report['path'];
  late final _content = FirebaseFirestore.instance.doc(_path).get();

  @override
  Widget build(BuildContext context) {
    final isProfile = _path.startsWith('users/');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_reasonLabel(context, '${widget.report['reason']}'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            FutureBuilder(
              future: _content,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(context.l10n.checkConnection);
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final data = snapshot.data!.data();
                return Text(data == null
                    ? context.l10n.reportedContentGone
                    : isProfile
                        ? '${_fullName(data)}\n${data['aboutMe'] ?? ''}'.trim()
                        : '${data['text'] ?? ''}');
              },
            ),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          UserProfile(uid: widget.report['reportedUserId']),
                    ),
                  ),
                  child: Text(context.l10n.viewProfile),
                ),
                TextButton(
                  onPressed: () =>
                      widget.onResolve(context, _path, remove: false),
                  child: Text(context.l10n.dismiss),
                ),
                if (!isProfile)
                  TextButton(
                    onPressed: () =>
                        widget.onResolve(context, _path, remove: true),
                    child: Text(context.l10n.delete,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
