import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/notification_service.dart';

void main() {
  test('firestore.rules accepts the platform each phone sends', () {
    final allowed = RegExp(r'data\.platform in \[([^\]]*)\]')
        .firstMatch(File('firestore.rules').readAsStringSync())!
        .group(1)!;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(allowed, contains("'$pushPlatform'"));
    }
  });
}
