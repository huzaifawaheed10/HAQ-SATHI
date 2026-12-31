import 'package:material_ui/material_ui.dart';

/// The two colours of a [HaqColumn].
enum HaqColumnLook {
  green([
    Color(0xFF0F4333),
    Color(0xFF2E8767),
    Color(0xFF134E3A),
    Color(0xFF0A3123),
  ], Color(0xFF49A585)),
  brass([
    Color(0xFF8A611C),
    Color(0xFFEAC67C),
    Color(0xFFB68938),
    Color(0xFF7A5416),
  ], Color(0xFFF6E2A9));

  const HaqColumnLook(this.side, this.top);
  final List<Color> side;
  final Color top;
}

/// A round column of a chart. It is flat on the ground, and nothing at all
/// when its [height] is 0.
class HaqColumn extends StatelessWidget {
  const HaqColumn(this.look, {super.key, required this.height});
  final HaqColumnLook look;
  final double height;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 22),
    child: CustomPaint(
      size: Size(double.infinity, height),
      painter: _ColumnPainter(look),
    ),
  );
}

class _ColumnPainter extends CustomPainter {
  const _ColumnPainter(this.look);
  final HaqColumnLook look;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height == 0) return;
    final box = Offset.zero & size;
    canvas
      ..drawRRect(
        RRect.fromRectAndCorners(
          box,
          bottomLeft: const Radius.circular(4),
          bottomRight: const Radius.circular(4),
        ),
        Paint()
          ..shader = LinearGradient(
            colors: look.side,
            stops: const [0, .38, .7, 1],
          ).createShader(box),
      )
      ..drawOval(
        Rect.fromLTWH(0, -5, size.width, 10),
        Paint()..color = look.top,
      );
  }

  @override
  bool shouldRepaint(_ColumnPainter old) => old.look != look;
}
