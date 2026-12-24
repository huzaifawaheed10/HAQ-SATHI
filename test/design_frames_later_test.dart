import 'package:flutter_test/flutter_test.dart';

import 'support/design_checks.dart';
import 'support/design_frames.dart';

/// The screens of the design from S13 on.
void main() {
  setUpAll(loadAppFonts);
  checkDesign(designFrames.skip(13));
}
