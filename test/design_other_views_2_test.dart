import 'package:flutter_test/flutter_test.dart';

import 'support/design_checks.dart';
import 'support/design_frames.dart';

void main() {
  setUpAll(loadAppFonts);
  checkDesign(quarterOfViews(2));
}
