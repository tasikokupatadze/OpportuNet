import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/home_feed.dart';

void main() {
  final now = DateTime(2026, 11, 24);

  List<String> rank(List<Map<String, dynamic>> items,
      {int? age, Set<String> interests = const {}}) {
    items.sort((a, b) =>
        compareForYou(a, b, age: age, interests: interests, now: now));
    return [for (final item in items) item['title'] as String];
  }

  test('ageFits reads ranges, plus and single ages', () {
    expect(ageFits('14-18', 15), isTrue);
    expect(ageFits('14-18', 19), isFalse);
    expect(ageFits('16+', 17), isTrue);
    expect(ageFits('16+', 15), isFalse);
    expect(ageFits('', 15), isTrue);
  });

  test('ageFits reads "under", grades and sentences', () {
    expect(ageFits('Under 20', 15), isTrue);
    expect(ageFits('Under 20', 20), isFalse);
    expect(ageFits('Grades 9-12', 15), isTrue);
    expect(ageFits('Grades 9-12', 12), isFalse);
    expect(ageFits('2nd-6th grade', 16), isFalse);
    expect(ageFits('Grades 5–7 (junior) and 8–12 (senior)', 11), isTrue);
    expect(ageFits('Grades 5–7 (junior) and 8–12 (senior)', 16), isTrue);
    expect(
        ageFits(
            'High school students (grades 9-12), ages 13-19, in teams of 2-4',
            13),
        isTrue);
    expect(ageFits('Ages 18-30 on 15 January 2027; EU nationals', 16), isFalse);
    expect(ageFits('Students aged 13 to 19; no country limit', 16), isTrue);
    expect(ageFits('Anyone 13+ (under-18s need consent)', 16), isTrue);
    expect(ageFits('Students from any country; teams of 1 to 4', 16), isTrue);
    expect(ageFits('School and university students', 16), isTrue);
  });

  test('For you hides closed, wrong-age and other-subject listings', () {
    bool suits(Map<String, dynamic> data) =>
        suitsStudent(data, age: 15, interests: {'maths'}, now: now);
    expect(suits({'subjects': ['Maths']}), isTrue);
    expect(suits({'subjects': ['Maths'], 'deadline': '2026-11-01'}), isFalse);
    expect(suits({'subjects': ['Maths'], 'age': '18+'}), isFalse);
    expect(suits({'subjects': ['Physics']}), isFalse);
    // No subject, or none a student could pick: kept.
    expect(suits({}), isTrue);
    expect(suits({'subjects': ['Environment']}), isTrue);
    expect(suitsStudent({'subjects': ['Physics']}, now: now), isTrue);
  });

  test('open listings come before closed ones', () {
    expect(
      rank([
        {'title': 'closed', 'deadline': '2026-11-01'},
        {'title': 'open', 'deadline': '2026-12-20'},
      ]),
      ['open', 'closed'],
    );
  });

  test('age fit, then interests, then soonest deadline', () {
    expect(
      rank(
          [
            {'title': 'soonest', 'deadline': '2026-11-30'},
            {
              'title': 'maths',
              'deadline': '2026-12-30',
              'subjects': ['Maths'],
            },
            {
              'title': 'too old',
              'deadline': '2026-12-01',
              'age': '18+',
              'subjects': ['Maths'],
            },
          ],
          age: 15,
          interests: {'maths'}),
      ['maths', 'soonest', 'too old'],
    );
  });

  test('an empty profile falls back to soonest deadline', () {
    expect(
      rank([
        {'title': 'later', 'deadline': '2026-12-30'},
        {'title': 'no deadline'},
        {'title': 'sooner', 'deadline': '2026-12-01'},
      ]),
      ['sooner', 'later', 'no deadline'],
    );
  });
}
