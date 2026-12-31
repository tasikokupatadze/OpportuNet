import 'app_ui.dart';
import 'opportunity_stats.dart';
import 'saved_opportunities.dart';
import 'sponsored.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// The app's page in this device's store. Apple rejects iPhone apps that link
/// to another store.
String get storeUrl => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
    ? 'https://apps.apple.com/app/id6852046230'
    : 'https://play.google.com/store/apps/details?id=com.opportunet.app';

/// The text sent when a student shares an opportunity: title, its website
/// (when it has one) and a line pointing to the app.
String opportunityShareText(String title, String website, String appLine) => [
      title.trim(),
      website.trim(),
      appLine
    ].where((line) => line.isNotEmpty).join('\n');

/// The page a listing's website field points to, or null when the field does
/// not hold a web address (some listings have other text pasted there).
Uri? websiteUri(String website) {
  var text = website.trim();
  // Links saved without a scheme ("example.org") can't be launched.
  if (!text.contains(RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://'))) {
    text = 'https://$text';
  }
  final url = Uri.tryParse(text);
  // Listings can start as drafts from outside feeds: web pages only.
  if (url == null || !const {'https', 'http'}.contains(url.scheme)) return null;
  // An email address parses as a page with a user name before the "@".
  if (url.userInfo.isNotEmpty) return null;
  // Uri percent-encodes characters that can't be in a host instead of failing.
  final String host;
  try {
    host = Uri.decodeComponent(url.host);
  } catch (_) {
    return null;
  }
  final domain =
      RegExp(r'^[\p{L}\p{M}\p{N}-]+(\.[\p{L}\p{M}\p{N}-]+)+$', unicode: true);
  return domain.hasMatch(host) ? url : null;
}

class ActivityDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> activity;

  const ActivityDetailsScreen({super.key, required this.activity});

  Future<void> _launchWebsite(Uri url) async {
    // Don't gate on canLaunchUrl: it reports false on Android 11+ when the
    // browser isn't visible to the app, even though launching works.
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _share(
      BuildContext context, String title, String website) async {
    final box = context.findRenderObject() as RenderBox?;
    final text = opportunityShareText(
        title, website, context.l10n.shareFoundOn(storeUrl));
    final result = await SharePlus.instance.share(ShareParams(
      text: text,
      subject: title,
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
    if (result.status != ShareResultStatus.dismissed) {
      logOpportunityEvent(activity, StatEvent.share);
    }
  }

  @override
  Widget build(BuildContext context) {
    logOpportunityEvent(activity, StatEvent.view);
    final title = activity["title"] ?? "";

    final description = activity["description"] ?? "";
    final website = (activity["website"] ?? "").toString();
    final websiteUrl = websiteUri(website);
    final rawAge =
        (activity["ageRequirements"] ?? activity["age"] ?? "").toString();
    final age = rawAge.trim().isEmpty ? context.l10n.notSpecified : rawAge;
    final rawCost = (activity["cost"] ?? "").toString();
    final cost =
        rawCost.trim().isEmpty ? context.l10n.costNotSpecified : rawCost;
    final imageUrl = activity["imageUrl"] as String?;

    return Scaffold(
      appBar: AppBar(
        title: Image.asset('assets/opportunet1.png', height: 60),
        centerTitle: true,
        actions: [
          Builder(
            builder: (buttonContext) => IconButton(
              tooltip: context.l10n.share,
              icon: Icon(Icons.share_outlined),
              onPressed: () => _share(
                  buttonContext, title, websiteUrl == null ? '' : website),
            ),
          ),
          SaveOpportunityButton(data: activity),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ContentWidth(
          maxWidth: 850,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imageUrl != null && imageUrl.isNotEmpty)
                  Image.network(
                    imageUrl,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => SizedBox(
                      height: 220,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, size: 56),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 220,
                    width: double.infinity,
                    color: context.isDark
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).colorScheme.primary,
                    child: const Icon(Icons.image, size: 80),
                  ),
                Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isSponsored(activity)) ...[
                        const SizedBox(height: 10),
                        const SponsoredNotice(),
                      ],
                      SizedBox(height: 24),
                      Text(
                        context.l10n.description,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      Text(description),
                      SizedBox(height: 24),
                      Divider(),
                      ListTile(
                        leading: Icon(Icons.people),
                        title: Text(
                          context.l10n.ageRequirements,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(age),
                      ),
                      ListTile(
                        leading: Icon(Icons.attach_money),
                        title: Text(
                          context.l10n.cost,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(cost),
                      ),
                      SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: websiteUrl == null
                              ? null
                              : () => _launchWebsite(websiteUrl),
                          icon: Icon(Icons.open_in_new),
                          label: Text(
                            context.l10n.visitWebsite,
                            style: TextStyle(fontWeight: FontWeight.bold),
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
    );
  }
}
