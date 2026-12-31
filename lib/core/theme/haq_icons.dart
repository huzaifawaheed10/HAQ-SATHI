import 'package:flutter/widgets.dart';

/// The icons of the design: lines with round ends. Written by
/// design/icons/make_haq_icons.py, which draws them into the font.
abstract final class HaqIcons {
  /// A key that confirms.
  static const check = IconData(0xe900, fontFamily: _font);

  /// A small check.
  static const tick = IconData(0xe901, fontFamily: _font);

  static const person = IconData(0xe902, fontFamily: _font);

  static const briefcase = IconData(0xe903, fontFamily: _font);

  static const shield = IconData(0xe904, fontFamily: _font);

  static const book = IconData(0xe905, fontFamily: _font);

  static const pin = IconData(0xe906, fontFamily: _font);

  static const inbox = IconData(0xe907, fontFamily: _font);

  static const bars = IconData(0xe908, fontFamily: _font);

  static const chat = IconData(0xe909, fontFamily: _font);

  static const warning = IconData(0xe90a, fontFamily: _font);

  static const scales = IconData(0xe90b, fontFamily: _font);

  static const clock = IconData(0xe90c, fontFamily: _font);

  static const grid = IconData(0xe90d, fontFamily: _font);

  static const flag = IconData(0xe90e, fontFamily: _font);

  /// To the next page.
  static const forward = IconData(
    0xe90f,
    fontFamily: _font,
    matchTextDirection: true,
  );

  /// To the page before.
  static const back = IconData(
    0xe910,
    fontFamily: _font,
    matchTextDirection: true,
  );

  static const close = IconData(0xe911, fontFamily: _font);

  static const plus = IconData(0xe912, fontFamily: _font);

  static const phone = IconData(0xe913, fontFamily: _font);

  /// An SMS.
  static const message = IconData(0xe914, fontFamily: _font);

  static const share = IconData(0xe915, fontFamily: _font);

  static const file = IconData(0xe916, fontFamily: _font);

  static const search = IconData(0xe917, fontFamily: _font);

  static const sliders = IconData(0xe918, fontFamily: _font);

  static const mic = IconData(0xe919, fontFamily: _font);

  static const play = IconData(0xe91a, fontFamily: _font);

  static const speaker = IconData(0xe91b, fontFamily: _font);

  static const star = IconData(0xe91c, fontFamily: _font);

  /// A star that is not given.
  static const starLine = IconData(0xe91d, fontFamily: _font);

  static const stop = IconData(0xe91e, fontFamily: _font);

  /// A menu.
  static const dots = IconData(0xe91f, fontFamily: _font);

  /// A list to choose from.
  static const down = IconData(0xe920, fontFamily: _font);

  /// A file with text.
  static const document = IconData(0xe921, fontFamily: _font);

  /// The card of a lawyer.
  static const card = IconData(0xe922, fontFamily: _font);

  static const bell = IconData(0xe923, fontFamily: _font);

  static const block = IconData(0xe924, fontFamily: _font);

  static const refused = IconData(0xe925, fontFamily: _font);

  static const lock = IconData(0xe926, fontFamily: _font);

  /// Signing out.
  static const leave = IconData(
    0xe927,
    fontFamily: _font,
    matchTextDirection: true,
  );

  static const bin = IconData(0xe928, fontFamily: _font);

  static const pencil = IconData(0xe929, fontFamily: _font);

  static const calendar = IconData(0xe92a, fontFamily: _font);

  static const camera = IconData(0xe92b, fontFamily: _font);

  /// A reminder.
  static const alarm = IconData(0xe92c, fontFamily: _font);

  static const alarmOff = IconData(0xe92d, fontFamily: _font);

  static const micOff = IconData(0xe92e, fontFamily: _font);

  static const personOff = IconData(0xe92f, fontFamily: _font);

  static const phoneOff = IconData(0xe930, fontFamily: _font);

  static const phoneShared = IconData(0xe931, fontFamily: _font);

  /// Sharing that ended.
  static const unlinked = IconData(0xe932, fontFamily: _font);

  static const _font = 'HaqIcons';
}
