import 'package:material_ui/material_ui.dart';

/// The colours of design/haqsathi-3d-design.html, for light and dark.
class HaqPalette {
  const HaqPalette._({
    required this.sheet,
    required this.sheetTop,
    required this.bar,
    required this.well,
    required this.mint,
    required this.pill,
    required this.ink,
    required this.inkSoft,
    required this.mute,
    required this.faint,
    required this.green,
    required this.line,
    required this.edge,
    required this.track,
    required this.off,
    required this.goldBack,
    required this.goldInk,
    required this.redBack,
    required this.redInk,
    required this.redText,
    required this.star,
    required this.dot,
    required this.bone1,
    required this.bone2,
    required this.bone3,
    required this.field1,
    required this.field2,
    required this.field3,
    required this.alarm1,
    required this.alarm2,
    required this.alarm3,
    required this.key1,
    required this.key2,
    required this.keyLine,
    required this.keyEdge,
    required this.keyInk,
    required this.quietRed1,
    required this.quietRed2,
    required this.quietRedLine,
    required this.quietRedEdge,
    required this.chosen,
    required this.chosenEdge,
    required this.tab,
    required this.switchOff,
    required this.shade,
  });

  static const _light = HaqPalette._(
    sheet: Color(0xFFFFFFFF),
    sheetTop: Color(0xFFE9EEEA),
    bar: Color(0xFFFFFFFF),
    well: Color(0xFFFFFFFF),
    mint: Color(0xFFE3EFE9),
    pill: Color(0xFFE3EFE9),
    ink: Color(0xFF13221B),
    inkSoft: Color(0xFF3B4B43),
    mute: Color(0xFF56665E),
    faint: Color(0xFF8CA096),
    green: Color(0xFF134E3A),
    line: Color(0xFFDCE6E0),
    edge: Color(0xFFC5DDD1),
    track: Color(0xFFDDE8E2),
    off: Color(0xFFDDE5E0),
    goldBack: Color(0xFFF6EBD2),
    goldInk: Color(0xFF6E4C14),
    redBack: Color(0xFFFBE1DD),
    redInk: Color(0xFF98190F),
    redText: Color(0xFFA3201A),
    star: Color(0xFFB68938),
    dot: Color(0xFF134E3A),
    bone1: Color(0xFFD3DFD8),
    bone2: Color(0xFFC6D4CC),
    bone3: Color(0xFFE0E9E4),
    field1: Color(0xFF2B7A5E),
    field2: Color(0xFF1A5C46),
    field3: Color(0xFF0F4333),
    alarm1: Color(0xFFE8584B),
    alarm2: Color(0xFFB92A20),
    alarm3: Color(0xFF8A1912),
    key1: Color(0xFFFFFFFF),
    key2: Color(0xFFF3F7F4),
    keyLine: Color(0xFFD5E2DA),
    keyEdge: Color(0xFFBDD1C6),
    keyInk: Color(0xFF134E3A),
    quietRed1: Color(0xFFFFFFFF),
    quietRed2: Color(0xFFFDF3F1),
    quietRedLine: Color(0xFFEBC4BF),
    quietRedEdge: Color(0xFFDDA9A3),
    chosen: Color(0xFF134E3A),
    chosenEdge: Color(0xFF092C20),
    tab: Color(0xFFDCEBE3),
    switchOff: Color(0xFFC4D2CA),
    shade: Color(0xFF13221B),
  );

  static const _dark = HaqPalette._(
    sheet: Color(0xFF14211B),
    sheetTop: Color(0xFF0F1A15),
    bar: Color(0xFF101A15),
    well: Color(0xFF0D1712),
    mint: Color(0xFF1D3128),
    pill: Color(0xFF233B30),
    ink: Color(0xFFE9F2ED),
    inkSoft: Color(0xFFC6D5CD),
    mute: Color(0xFFA6B8AF),
    faint: Color(0xFF7E9389),
    green: Color(0xFF83D0AE),
    line: Color(0xFF2A3C33),
    edge: Color(0xFF3C574A),
    track: Color(0xFF26382F),
    off: Color(0xFF22312A),
    goldBack: Color(0xFF3B3018),
    goldInk: Color(0xFFF0CF86),
    redBack: Color(0xFF4A211D),
    redInk: Color(0xFFFFB3AA),
    redText: Color(0xFFFF9E93),
    star: Color(0xFFDDB05A),
    dot: Color(0xFF2E8767),
    bone1: Color(0xFF2C3F36),
    bone2: Color(0xFF22332B),
    bone3: Color(0xFF24352D),
    field1: Color(0xFF1F5E48),
    field2: Color(0xFF124535),
    field3: Color(0xFF0A3024),
    alarm1: Color(0xFFC4463B),
    alarm2: Color(0xFF97231B),
    alarm3: Color(0xFF651410),
    key1: Color(0xFF2A4136),
    key2: Color(0xFF20332A),
    keyLine: Color(0xFF3A5447),
    keyEdge: Color(0xFF0A120E),
    keyInk: Color(0xFF9ADDBF),
    quietRed1: Color(0xFF3E2623),
    quietRed2: Color(0xFF33201D),
    quietRedLine: Color(0xFF63352F),
    quietRedEdge: Color(0xFF160B0A),
    chosen: Color(0xFF1B6B50),
    chosenEdge: Color(0xFF06170F),
    tab: Color(0xFF24402F),
    switchOff: Color(0xFF3B4D44),
    shade: Color(0xFF000000),
  );

  /// The paper that every page stands on.
  final Color sheet;

  /// The edge of the paper under the bookshelf.
  final Color sheetTop;

  /// The tabs at the bottom.
  final Color bar;

  /// A field to type in and an empty check box.
  final Color well;

  /// The light field of pages with a red object.
  final Color mint;

  /// A label, and a full box of the code.
  final Color pill;

  /// Titles and what counts.
  final Color ink;

  /// Longer text.
  final Color inkSoft;

  /// What can be read last: names of values, hints.
  final Color mute;

  /// Lines of lists that say what does not work.
  final Color faint;

  /// Links, numbers and notes.
  final Color green;

  /// Between two rows.
  final Color line;

  /// Around a field to type in.
  final Color edge;

  /// A bar or a slider that is not full.
  final Color track;

  /// A button that cannot be pressed.
  final Color off;

  /// A golden label.
  final Color goldBack;
  final Color goldInk;

  /// A red label.
  final Color redBack;
  final Color redInk;

  /// Red words on the paper.
  final Color redText;
  final Color star;
  final Color dot;

  /// What stands in place of text while it loads.
  final Color bone1;
  final Color bone2;
  final Color bone3;

  /// The coloured field at the top, from its light to its edge.
  final Color field1;
  final Color field2;
  final Color field3;

  /// The same in red, for an arrest.
  final Color alarm1;
  final Color alarm2;
  final Color alarm3;

  /// A quiet button: its face, line, edge and letters.
  final Color key1;
  final Color key2;
  final Color keyLine;
  final Color keyEdge;
  final Color keyInk;

  /// The same for deleting and rejecting.
  final Color quietRed1;
  final Color quietRed2;
  final Color quietRedLine;
  final Color quietRedEdge;

  /// What is chosen.
  final Color chosen;
  final Color chosenEdge;

  /// Under the chosen tab.
  final Color tab;
  final Color switchOff;

  /// Of a shadow, before it is made see-through.
  final Color shade;

  /// The same in light and dark.
  static const accent = Color(0xFF134E3A);
  static const urgentRed = Color(0xFFB3261E);

  /// The thin line around what is chosen, or has the keyboard.
  static const gold = Color(0xFFB68938);

  /// Letters on brass.
  static const onBrass = Color(0xFF3E2B08);

  /// Letters pressed in gold, as on a book and a name plate.
  static const goldLetters = Color(0xFFFFE3A3);

  static HaqPalette of(BuildContext context) =>
      forBrightness(Theme.of(context).brightness);

  static HaqPalette forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;
}
