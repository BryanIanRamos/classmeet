import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/mascot_samples.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_match.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_board.dart';
import 'package:classmeet/features/profile/presentation/widgets/owl_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Semester Rush tokens wear their players' owls (D-44).

const _you = RushPlayer(id: RushState.you, name: 'You');
const _ara = RushPlayer(id: 'ara-dela-cruz', name: 'Ara');
const _cy = RushPlayer(
  id: 'classmate-1',
  name: 'Cy',
  level: RushLevel.freshman,
);
const _di = RushPlayer(id: 'classmate-2', name: 'Di', level: RushLevel.senior);

final _match = RushMatch(
  players: const [_you, _ara, _cy, _di],
  length: RushLength.full,
  board: RushBoard(),
);

Future<OwlLook> _lookOf(WidgetTester tester, String id) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
      child: MaterialApp(
        home: Center(
          child: RushToken(match: _match, id: id),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.widget<OwlView>(find.byType(OwlView)).look;
}

void main() {
  testWidgets('the user wears their own owl', (tester) async {
    expect(
      (await _lookOf(tester, RushState.you)).pieces,
      sampleMyMascot.look.pieces,
    );
  });

  testWidgets('a person wears theirs', (tester) async {
    expect(
      (await _lookOf(tester, _ara.id)).pieces,
      sampleMascots['ara-dela-cruz']!.look.pieces,
    );
  });

  testWidgets('computer classmates wear an owl each', (tester) async {
    final cy = await _lookOf(tester, _cy.id);
    final di = await _lookOf(tester, _di.id);
    expect(cy.pieces, RushLook.botLooks[0].pieces);
    expect(di.pieces, RushLook.botLooks[1].pieces);
  });

  testWidgets('a token stands still', (tester) async {
    await _lookOf(tester, RushState.you);
    expect(tester.widget<OwlView>(find.byType(OwlView)).animate, isFalse);
  });
}
