import 'dart:async';

import 'package:classmeet/core/router/page_stack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _page(String name) => Text(name, textDirection: TextDirection.ltr);

/// `/a` with `/a/b` and `/a/c` under it, and `/s` inside a shell.
GoRouter _router() => GoRouter(
  initialLocation: '/a',
  routes: [
    GoRoute(
      path: '/a',
      builder: (_, _) => _page('a'),
      routes: [
        GoRoute(path: 'b', builder: (_, _) => _page('b')),
        GoRoute(path: 'c', builder: (_, _) => _page('c')),
      ],
    ),
    ShellRoute(
      builder: (_, _, child) => child,
      routes: [GoRoute(path: '/s', builder: (_, _) => _page('s'))],
    ),
  ],
);

Future<GoRouter> _open(WidgetTester tester) async {
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('lists a page and the pages pushed over it', (tester) async {
    final router = await _open(tester);
    expect(pageLocations(router), ['/a']);
    expect(pageUnderIs(router, '/a'), isFalse, reason: 'nothing under');

    unawaited(router.push('/a/b'));
    await tester.pumpAndSettle();
    expect(pageLocations(router), ['/a', '/a/b']);
    expect(pageUnderIs(router, '/a'), isTrue);

    unawaited(router.pushReplacement('/a/c'));
    await tester.pumpAndSettle();
    expect(pageLocations(router), ['/a', '/a/c']);
    expect(pageUnderIs(router, '/a'), isTrue);
    expect(pageUnderIs(router, '/a/b'), isFalse);
  });

  testWidgets('lists the parents of a page gone to', (tester) async {
    final router = await _open(tester);
    router.go('/a/b');
    await tester.pumpAndSettle();
    expect(pageLocations(router), ['/a', '/a/b']);
    expect(pageUnderIs(router, '/a'), isTrue);
  });

  testWidgets('leaves shells out', (tester) async {
    final router = await _open(tester);
    router.go('/s');
    await tester.pumpAndSettle();
    expect(pageLocations(router), ['/s']);

    unawaited(router.push('/a'));
    await tester.pumpAndSettle();
    expect(pageLocations(router), ['/s', '/a']);
    expect(pageUnderIs(router, '/s'), isTrue);
  });
}
