import 'package:flutter_test/flutter_test.dart';

import 'support/design_frames.dart';
import 'support/phone_fit.dart';

/// The pages of the design on the phone that the app is shown on, up to S12.
/// The others follow in the files beside this one, which run side by side.
void main() {
  setUpAll(loadAppFonts);
  checkFit(designFrames.take(13));
}
