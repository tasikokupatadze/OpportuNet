import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/activitydetails.dart';

void main() {
  test('web addresses are kept, with https added when missing', () {
    expect('${websiteUri('https://www.ibo-info.org/en/')}',
        'https://www.ibo-info.org/en/');
    expect('${websiteUri(' example.org/apply?x=1 ')}',
        'https://example.org/apply?x=1');
    expect(websiteUri('https://მაგალითი.გე/ka'), isNotNull);
  });

  test('text that is not a web address is refused', () {
    for (final text in [
      '',
      'Not stated',
      'The International Physics Olympiad (IPhO) is the most prestigious '
          'competition for secondary school students.',
      'javascript:alert(1)',
      'ftp://example.org',
      'mailto:a@example.org',
      'a@example.org',
    ]) {
      expect(websiteUri(text), isNull, reason: text);
    }
  });
}
