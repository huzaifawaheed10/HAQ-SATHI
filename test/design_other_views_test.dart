import 'package:flutter_test/flutter_test.dart';

import 'support/design_checks.dart';
import 'support/design_frames.dart';

/// What the app shows besides the screens of the design.
void main() {
  setUpAll(loadAppFonts);
  checkDesign(otherViews);
}
