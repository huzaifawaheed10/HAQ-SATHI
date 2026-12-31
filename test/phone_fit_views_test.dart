import 'package:flutter_test/flutter_test.dart';

import 'support/design_frames.dart';
import 'support/phone_fit.dart';

/// What the design does not show, on the phone that the app is shown on.
void main() {
  setUpAll(loadAppFonts);
  checkFit(quarterOfViews(1).followedBy(quarterOfViews(2)));
}
