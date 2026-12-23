import 'package:classmeet/core/format/count_noun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nounFor is singular for 1 only', () {
    expect(nounFor(1, 'item'), 'item');
    expect(nounFor(0, 'item'), 'items');
    expect(nounFor(3, 'item'), 'items');
    expect(nounFor(2, 'quiz', 'quizzes'), 'quizzes');
  });

  test('countNoun adds the count', () {
    expect(countNoun(1, 'reviewer'), '1 reviewer');
    expect(countNoun(0, 'set'), '0 sets');
    expect(countNoun(8, 'quiz', 'quizzes'), '8 quizzes');
  });
}
