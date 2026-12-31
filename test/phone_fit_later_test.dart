import 'package:flutter_test/flutter_test.dart';

import 'support/design_frames.dart';
import 'support/phone_fit.dart';

/// The pages of the design from S13 on, on the phone that the app is shown on.
void main() {
  setUpAll(loadAppFonts);
  checkFit(designFrames.skip(13));
}
