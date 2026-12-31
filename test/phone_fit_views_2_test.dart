import 'package:flutter_test/flutter_test.dart';

import 'support/design_frames.dart';
import 'support/phone_fit.dart';

/// The other half of what the design does not show, on the same phone.
void main() {
  setUpAll(loadAppFonts);
  checkFit(quarterOfViews(3).followedBy(quarterOfViews(4)));
}
