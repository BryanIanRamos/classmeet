import 'package:go_router/go_router.dart';

/// The locations of the pages [router] shows, bottom to top, shells left out:
/// `['/home', '/play/mistakes', '/play/results/attempt-2']` for results
/// pushed over the Mistake Bank, itself pushed over Home.
List<String> pageLocations(GoRouter router) {
  final locations = <String>[];
  void walk(List<RouteMatchBase> matches) {
    for (final match in matches) {
      switch (match) {
        case ShellRouteMatch():
          walk(match.matches);
        case RouteMatch():
          locations.add(match.matchedLocation);
        default:
          break;
      }
    }
  }

  walk(router.routerDelegate.currentConfiguration.matches);
  return locations;
}

/// Whether the page under the top one is at [location] (so popping returns
/// to it).
bool pageUnderIs(GoRouter router, String location) {
  final locations = pageLocations(router);
  return locations.length >= 2 && locations[locations.length - 2] == location;
}

/// Pops back to the page at [location] when it is under the top one, or
/// replaces the top page with it when it is not (a deep link): "Edit setup"
/// on "Generation interrupted" and "Regenerate" on "Review questions" back
/// to step 2 of the quiz wizard (115).
void popBackTo(GoRouter router, String location) {
  final locations = pageLocations(router);
  final at = locations.lastIndexOf(location);
  if (at < 0 || at == locations.length - 1) {
    router.pushReplacement(location);
    return;
  }
  for (var i = locations.length - 1; i > at; i--) {
    router.pop();
  }
}
