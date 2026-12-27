import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/home_feed.dart';

void main() {
  // Mostly real costs from published listings.
  const costs = {
    CostKind.free: [
      'Free',
      'free',
      '0',
      r'$0',
      '0 GEL',
      'უფასო',
      'Free for students',
      'Free for students, 20 EUR for others',
      'No entry fee',
      r'Free; $10,000 scholarships and $1,000 project grants available',
      'Free (state tuition funding; amount not stated on the page)',
      'Free tuition, 43,700 HUF monthly stipend; does not cover all living costs',
      'Free (GBP 5 late registration fee after 20 December 2026)',
      'Covers tuition and participation fee; one option also covers housing',
      'Fully funded',
    ],
    CostKind.paid: [
      '20 EUR',
      'first round fee- 25 lari',
      'participation fee- 15-20 lari',
      'Registration fee (amount not stated)',
      '35 USD entry fee for non-US schools (25 USD for US schools)',
      r'S$68 per student (fee-waiver places available)',
      'Qualification Round free; Semi-Final registration 12 EUR',
      '1200 EUR; free housing',
      '100 GEL',
      'ფასიანი',
    ],
    CostKind.unknown: [
      '',
      'Not stated',
      r'Not stated (no entry fee mentioned); $10,200 in prizes',
      'Not stated (participation fees may apply)',
      'Fee not stated; prizes of 250, 150 and 100 USD',
      'Government scholarship; exact coverage not stated on the ministry page',
    ],
  };
  costs.forEach((kind, texts) {
    for (final text in texts) {
      test('"$text" is ${kind.name}', () => expect(costKind(text), kind));
    }
  });

  test('"not free" is not read as free', () {
    expect(costKind('Not free'), isNot(CostKind.free));
  });
}
