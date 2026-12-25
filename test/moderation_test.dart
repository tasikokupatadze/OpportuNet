import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/moderation.dart';

void main() {
  test('blocks abusive words in any case and with endings', () {
    for (final text in [
      'What the FUCKING hell',
      'you bitch!',
      'შე ნაბიჭვარო'
    ]) {
      expect(hasBlockedLanguage(text), isTrue, reason: text);
    }
  });

  test('allows harmless words that contain a blocked one', () {
    for (final text in [
      'Scunthorpe, shiitake and a snigger',
      'ტრაკტორი და ბოზბაში',
      'არ მოტყუვდე',
      'не надо колебаться',
      '',
    ]) {
      expect(hasBlockedLanguage(text), isFalse, reason: text);
    }
  });
}
