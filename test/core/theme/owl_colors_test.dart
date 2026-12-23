import 'package:classmeet/core/theme/owl_colors.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every feather colour and accent has its art colours', () {
    expect(
      OwlColors.feathers.keys,
      unorderedEquals([for (final f in OwlFeathers.values) f.name]),
    );
    expect(
      OwlColors.accents.keys,
      unorderedEquals([for (final a in OwlAccent.values) a.name]),
    );
  });

  test("the starter owl keeps the app's art colours", () {
    expect(OwlColors.feathers[OwlLook.starter.feathers.name], OwlColors.ocean);
    expect(OwlColors.accents[OwlLook.starter.accent.name], OwlColors.ink);
  });
}
