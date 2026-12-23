import 'package:classmeet/data/models/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Wallet', () {
    const w = Wallet(talons: 129, studyPoints: 300, xp: 40);

    test('defaults to zero', () {
      const z = Wallet();
      expect([z.talons, z.studyPoints, z.xp], [0, 0, 0]);
    });

    test('copyWith() keeps every field', () {
      final c = w.copyWith();
      expect([c.talons, c.studyPoints, c.xp], [129, 300, 40]);
    });

    test('copyWith changes only the given field', () {
      final c = w.copyWith(xp: 50);
      expect([c.talons, c.studyPoints, c.xp], [129, 300, 50]);
    });
  });
}
