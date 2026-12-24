import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The screens opened in place of each other, as the bottom tabs do, so that
/// Back can return to the one before instead of closing the app.
final class VisitedScreens {
  /// Oldest first, the current screen last, each screen once.
  final _locations = <String>[];

  /// The home screen starts again: Back closes the app from there.
  void opened(String location, {required bool isHome}) {
    if (isHome) return _locations.clear();
    _locations
      ..remove(location)
      ..add(location);
  }

  /// Leaves the current screen for the one before it. '/' is the home screen
  /// of the account, which the router picks.
  String leave() {
    if (_locations.isNotEmpty) _locations.removeLast();
    return _locations.lastOrNull ?? '/';
  }
}

final visitedScreensProvider = Provider((ref) => VisitedScreens());
