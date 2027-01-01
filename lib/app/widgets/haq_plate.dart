import 'package:material_ui/material_ui.dart';

import '../../core/theme/framed_picture.dart';

/// The brass plate with the name of a lawyer. Its frame with the screws keeps
/// its size; only the middle grows with the text.
class HaqPlate extends StatelessWidget {
  const HaqPlate({
    super.key,
    this.name,
    this.line,
    this.frame = 20,
    this.nameSize = 19,
    this.lineSize = 13.5,
    this.minHeight = 84,
    this.quietLine = false,
    this.onTap,
    this.child,
  });

  /// At the top of a page.
  const HaqPlate.large({super.key, this.name, this.line, this.child})
    : frame = 30,
      nameSize = 23,
      lineSize = 14.5,
      minHeight = 146,
      quietLine = false,
      onTap = null;

  /// One of two side by side.
  const HaqPlate.half({super.key, this.name, this.line, this.onTap})
    : frame = 20,
      nameSize = 17,
      lineSize = 12.5,
      minHeight = 104,
      quietLine = true,
      child = null;

  /// Null on a plate that waits for its name.
  final String? name;

  /// Under the name, such as the licence number.
  final String? line;

  /// How wide the frame is drawn.
  final double frame;
  final double nameSize;
  final double lineSize;
  final double minHeight;

  /// The [line] is a little darker, as on small plates.
  final bool quietLine;
  final VoidCallback? onTap;

  /// Under the [line], or in place of the texts.
  final Widget? child;

  static const nameColor = Color(0xFFFFE9B8);
  static const lineColor = Color(0xFFEDE2C6);

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    // English lines are closer together than on paper.
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(frame / 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D131F1B),
            offset: Offset(0, 7),
            blurRadius: 7,
            spreadRadius: -2,
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: FramedPicture(
          image: const ExactAssetImage('assets/images/nameplate.webp'),
          // The frame is 78 dots wide in the picture.
          scale: 78 / frame,
          frame: EdgeInsets.all(frame),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(frame / 2),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: frame * 3,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: frame,
                  vertical: frame * .58,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (name case final name?)
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        // It is large already. More would break a long name.
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.6),
                        style: nameStyle(context, nameSize),
                      ),
                    if (line case final line?)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          line,
                          textAlign: TextAlign.center,
                          style: texts.bodySmall!
                              .copyWith(
                                color: quietLine
                                    ? const Color(0xFFE9DDBE)
                                    : lineColor,
                                fontWeight: FontWeight.w500,
                                shadows: _pressed,
                                height: urdu ? null : 1.3,
                              )
                              .apply(fontSizeDelta: lineSize - 14.5),
                        ),
                      ),
                    ?child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Of a name with letters of [size].
  static TextStyle nameStyle(BuildContext context, double size) =>
      Theme.of(context).textTheme.titleSmall!
          .copyWith(
            color: nameColor,
            shadows: _pressed,
            // English lines are closer together than on paper.
            height: Localizations.localeOf(context).languageCode == 'ur'
                ? null
                : 1.2,
          )
          .apply(fontSizeDelta: size - 17);

  static const _pressed = [
    Shadow(color: Color(0x99000000), offset: Offset(0, 1), blurRadius: 1),
  ];
}
