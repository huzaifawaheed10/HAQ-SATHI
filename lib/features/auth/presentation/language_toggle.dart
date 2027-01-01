import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';

/// The two-part EN / اردو switch in page headers.
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({this.onGreen = false, super.key});

  /// Light colours for use on the green header.
  final bool onGreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urdu = context.isUrdu;
    final c = context.haq;
    final still = MediaQuery.disableAnimationsOf(context);
    Widget part(String text, {required bool selected, required bool arabic}) =>
        AnimatedContainer(
          duration: Duration(milliseconds: still ? 0 : 180),
          curve: Curves.easeOutCubic,
          height: 26,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: !selected
                ? Colors.transparent
                : (onGreen ? Colors.white : HaqColors.green),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            text,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: arabic ? AppTheme.urduFont : AppTheme.bodyFont,
              fontSize: 11,
              height: arabic ? 1.5 : 1.2,
              letterSpacing: 0,
              fontWeight: FontWeight.w700,
              color: onGreen
                  ? (selected ? HaqColors.green : Colors.white)
                  : (selected ? Colors.white : c.mute),
            ),
          ),
        );
    return Semantics(
      button: true,
      label: urdu ? 'English' : 'اردو',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(settingsProvider.notifier).setLocale(urdu ? 'en' : 'ur');
        },
        child: SizedBox(
          height: 48,
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: onGreen ? const Color(0xE607211A) : c.background,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: onGreen ? HaqColors.brass : c.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                children: [
                  part('EN', selected: !urdu, arabic: false),
                  part('اردو', selected: urdu, arabic: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
