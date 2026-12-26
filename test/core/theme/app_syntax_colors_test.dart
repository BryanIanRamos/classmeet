import 'package:classmeet/core/theme/app_syntax_colors.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final MapEntry(key: name, value: color)
      in AppSyntaxColors.codeColors.entries) {
    test('$name passes AA on the code block', () {
      expect(
        contrast(color, AppSyntaxColors.background),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  test('code colours are told apart: no two are the same', () {
    final colors = AppSyntaxColors.codeColors.values.toList();
    expect(colors.toSet(), hasLength(colors.length));
  });

  test('the gutter stands apart from the block', () {
    expect(AppSyntaxColors.gutter, isNot(AppSyntaxColors.background));
  });
}
