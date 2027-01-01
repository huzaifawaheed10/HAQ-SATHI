import 'package:material_ui/material_ui.dart';

/// The room that Urdu letters need above and below the lines of [style] in a
/// box with an edge. They are drawn further up and down than lines of 2.1 em
/// reach: .3 em in most words, .55 em in a few, such as مکمل. None in English.
double urduRoom(BuildContext context, TextStyle style, double em) =>
    Localizations.localeOf(context).languageCode == 'ur'
    ? MediaQuery.textScalerOf(context).scale(style.fontSize!) * em
    : 0;
