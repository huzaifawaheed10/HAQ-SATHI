import 'package:material_ui/material_ui.dart';

/// One of the pictures in assets/images, as large as [size]. They only
/// decorate: a screen reader does not hear them, and they look the same in
/// Urdu and in dark mode.
class HaqPicture extends StatelessWidget {
  const HaqPicture(this.name, {super.key, required this.size});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/$name.webp',
    width: size,
    height: size,
    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
    excludeFromSemantics: true,
    gaplessPlayback: true,
  );
}
