import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_key.dart' show keyPress, paintSunk;
import '../../core/theme/haq_palette.dart';
import '../../features/account/domain/account_status.dart';
import '../../features/account/presentation/account_resolution_controller.dart';
import '../../l10n/generated/app_localizations.dart';
import '../router/route_access.dart';
import '../router/signed_in_user.dart';
import 'bell_button.dart';
import 'entry_header.dart' show OnField;
import 'haq_picture.dart';

/// The bell and the way to My Profile. They stand on every page that has the
/// four tabs of a citizen, always at the same place.
class CitizenButtons extends ConsumerWidget {
  const CitizenButtons({super.key, this.gap = 8});

  /// Between what stands before them and the area to tap.
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bell = ref.watch(citizenOwnerProvider) != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (bell) BellButton(gap: gap),
        ProfileButton(gap: bell ? 3 : gap),
      ],
    );
  }
}

/// The way to My Profile. Without an account it leads to sign up.
class ProfileButton extends ConsumerWidget {
  const ProfileButton({super.key, this.gap = 8});
  final double gap;

  static const medal = ValueKey('profile medal');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountResolutionProvider);
    // A lawyer or an administrator who reads the rights has no such tabs.
    if (account is AccountReady &&
        account.account.role != AccountRole.citizen) {
      return const SizedBox(width: 2);
    }
    final text = AppLocalizations.of(context);
    return MedalButton(
      medal: medal,
      gap: gap,
      tooltip: text.myProfile,
      onTap: () => unawaited(
        context.push(
          account is AccountSignedOut ? '/auth' : citizenProfilePath,
        ),
      ),
      // Head and shoulders, in the inner circle.
      child: const OverflowBox(
        minWidth: 0,
        minHeight: 0,
        maxWidth: 76,
        maxHeight: 76,
        alignment: Alignment.topCenter,
        child: HaqPicture('person', size: 76),
      ),
    );
  }
}

/// A round brass button with a picture, and a number on it when there is
/// something new.
class MedalButton extends StatefulWidget {
  const MedalButton({
    super.key,
    this.medal,
    required this.gap,
    required this.tooltip,
    this.label,
    this.count = 0,
    required this.onTap,
    required this.child,
  });
  final Key? medal;

  /// Between what stands before it and the area to tap.
  final double gap;
  final String tooltip;

  /// For screen readers, where the [tooltip] does not say all.
  final String? label;
  final int count;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<MedalButton> createState() => _MedalButtonState();
}

class _MedalButtonState extends State<MedalButton> {
  bool _down = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: widget.gap),
      child: Semantics(
        container: true,
        button: true,
        label: widget.label ?? widget.tooltip,
        onTap: widget.onTap,
        excludeSemantics: true,
        child: Tooltip(
          message: widget.tooltip,
          excludeFromSemantics: true,
          child: SizedBox.square(
            dimension: 48,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: AnimatedPadding(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : keyPress,
                    curve: Curves.easeOut,
                    padding: EdgeInsets.fromLTRB(
                      2,
                      _down ? 5 : 2,
                      2,
                      _down ? 0 : 2,
                    ),
                    child: _Medal(
                      key: widget.medal,
                      down: _down,
                      focused: _focused,
                      child: widget.child,
                    ),
                  ),
                ),
                if (widget.count > 0)
                  PositionedDirectional(
                    top: -3,
                    end: -3,
                    child: _Count(widget.count),
                  ),
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      splashFactory: NoSplash.splashFactory,
                      overlayColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      onTap: widget.onTap,
                      onHighlightChanged: (down) =>
                          setState(() => _down = down),
                      onFocusChange: (focused) =>
                          setState(() => _focused = focused),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Medal extends StatelessWidget {
  const _Medal({
    super.key,
    required this.down,
    required this.focused,
    required this.child,
  });
  final bool down;
  final bool focused;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final dark = OnField.of(context)?.isDark ?? false;
    return CustomPaint(
      painter: _MedalPainter(
        shade: p.shade.withValues(alpha: .5),
        down: down,
        ring: focused ? (dark ? Colors.white : p.green) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: ClipOval(child: child),
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter({
    required this.shade,
    required this.down,
    required this.ring,
  });
  final Color shade;
  final bool down;

  /// Around it while the keyboard is on it.
  final Color? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final center = box.center;
    if (!down) {
      canvas
        ..drawCircle(
          center + const Offset(0, 9),
          18,
          Paint()
            ..color = shade
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        )
        ..drawCircle(
          center + const Offset(0, 3),
          22,
          Paint()..color = const Color(0xFF5E4212),
        );
    }
    canvas.drawCircle(
      center,
      22,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-.683, -1.183),
          end: Alignment(.683, 1.183),
          colors: [Color(0xFFFFF1C9), Color(0xFFDDAB4F), Color(0xFF8F651C)],
          stops: [0, .42, 1],
        ).createShader(box),
    );
    final inner = RRect.fromRectAndRadius(
      box.deflate(3),
      const Radius.circular(19),
    );
    canvas
      ..drawRRect(
        inner,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(center.dx, 3 + 38 * .3),
            32.7,
            const [Color(0xFF3C8A6D), Color(0xFF124434)],
          ),
      )
      ..save()
      ..clipRRect(inner);
    paintSunk(
      canvas,
      inner,
      Colors.black.withValues(alpha: .45),
      from: 2,
      soft: 4,
    );
    canvas.restore();
    if (ring case final color?) {
      canvas.drawCircle(
        center,
        25.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.shade != shade || old.down != down || old.ring != ring;
}

/// It is as large as the medal needs it, also with large letters: a screen
/// reader says it.
class _Count extends StatelessWidget {
  const _Count(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    height: 19,
    constraints: const BoxConstraints(minWidth: 19),
    padding: const EdgeInsets.symmetric(horizontal: 4),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFC62828),
      borderRadius: BorderRadius.circular(9.5),
      border: Border.all(color: Colors.white, width: 1.5),
    ),
    child: Text(
      count > 99 ? '99+' : '$count',
      textScaler: TextScaler.noScaling,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11.5,
        height: 1,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
  );
}
