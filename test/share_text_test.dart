import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/activitydetails.dart';

void main() {
  test('share text has title, website and the app line', () {
    expect(opportunityShareText(' Math Olympiad ', 'https://a.org', 'App'),
        'Math Olympiad\nhttps://a.org\nApp');
  });

  test('the iPhone app never links to Google Play', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(storeUrl, startsWith('https://apps.apple.com/'));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(storeUrl, startsWith('https://play.google.com/'));
  });

  test('share text skips an empty website', () {
    expect(opportunityShareText('Camp', ' ', 'App'), 'Camp\nApp');
  });
}
