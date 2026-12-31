import 'package:material_ui/material_ui.dart';

import '../../../core/text/text_size.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_directory.dart';

/// The areas with a picture of their own, by their English names. The others
/// take that of the tax.
const _pictures = {
  'property': 'cat_property',
  'criminal': 'cat_criminal',
  'family': 'cat_family',
  'labour': 'cat_labour',
  'constitutional and human rights': 'cat_rights',
  'tax': 'cat_tax',
};

String _picture(PracticeCategory area) =>
    _pictures[area.nameEn.toLowerCase()] ?? 'cat_tax';

/// "Rights" for the area with the long name.
String _label(BuildContext context, PracticeCategory area) =>
    _picture(area) == 'cat_rights'
    ? AppLocalizations.of(context).discoverRights
    : area.label(Localizations.localeOf(context).languageCode);

TextStyle _letters(BuildContext context) =>
    Theme.of(context).textTheme.labelMedium!
        .copyWith(fontWeight: FontWeight.w700);

double _lineHeight(BuildContext context) {
  final style = _letters(context);
  return MediaQuery.textScalerOf(context).scale(style.fontSize!) *
      style.height!;
}

/// All areas in one row that scrolls sideways. Their pictures stand on the
/// edge of the sheet and their names below it.
class Categories extends StatelessWidget {
  const Categories(
    this.areas, {
    super.key,
    required this.label,
    required this.onChosen,
  });
  final List<PracticeCategory> areas;

  /// For screen readers.
  final String label;
  final ValueChanged<PracticeCategory> onChosen;

  static const _picture102 = 102.0;

  /// How far the row reaches over the sheet.
  static double overlap(BuildContext context) => 32 + _lineHeight(context);

  @override
  Widget build(BuildContext context) {
    final line = _lineHeight(context);
    final known = _pictures.keys.toList();
    int place(PracticeCategory area) {
      final at = known.indexOf(area.nameEn.toLowerCase());
      return at < 0 ? known.length : at;
    }

    final sorted = [
      for (var at = 0; at <= known.length; at++)
        ...areas.where((area) => place(area) == at),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: SizedBox(
        height: 126 + line,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: pageMargin(context) - 8),
          children: [
            for (final area in sorted)
              _Tile(
                onTap: () => onChosen(area),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      bottom: line - 1,
                      child: HaqPicture(_picture(area), size: _picture102),
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 84),
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
                      alignment: Alignment.bottomCenter,
                      child: Text(
                        _label(context, area),
                        maxLines: 1,
                        style: _letters(context)
                            .copyWith(color: HaqPalette.of(context).ink),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A few areas side by side, under each other in pairs with large letters. The
/// chosen one is marked.
class CategoryChoice extends StatelessWidget {
  const CategoryChoice(
    this.areas, {
    super.key,
    required this.chosen,
    required this.onChosen,
  });
  final List<PracticeCategory> areas;

  /// The id of the chosen one.
  final int? chosen;
  final ValueChanged<PracticeCategory> onChosen;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final column = box.maxWidth / areas.length;
        final large =
            MediaQuery.textScalerOf(context).scale(16) > 21 ||
            areas.any(
              (area) =>
                  textSize(
                    context,
                    _label(context, area),
                    _letters(context),
                  ).word >
                  column,
            );
        final width = large ? box.maxWidth / 2 : column;
        return Wrap(
          children: [
            for (final area in areas)
              SizedBox(
                width: width,
                child: Semantics(
                  selected: area.id == chosen,
                  child: _Tile(
                    onTap: () => onChosen(area),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: area.id == chosen ? p.pill : null,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2,
                          children: [
                            HaqPicture(_picture(area), size: 78),
                            Text(
                              _label(context, area),
                              textAlign: TextAlign.center,
                              style: _letters(context).copyWith(
                                color: area.id == chosen ? p.green : p.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: child,
        ),
      ),
    ),
  );
}
