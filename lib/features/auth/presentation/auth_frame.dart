import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import 'language_toggle.dart';

/// Page for signing in: Islamia College Peshawar at sunset, seen through an
/// embroidered arch,
/// with the form on a sheet that rises over the water.
class AuthFrame extends StatelessWidget {
  const AuthFrame({
    required this.children,
    this.title,
    this.compact = false,
    super.key,
  });

  final String? title;
  final List<Widget> children;

  /// Raises the sheet to make room for a longer form.
  final bool compact;

  static const _overlap = 30.0;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final full = math.min(screen.width * 0.98, screen.height * 0.45);
    final still = MediaQuery.disableAnimationsOf(context);
    return SystemBars(
      darkTop: true,
      child: Scaffold(
        backgroundColor: context.haq.card,
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Stack(
              children: [
                SizedBox(height: full, child: const _Scene()),
                Column(
                  children: [
                    AnimatedContainer(
                      duration: Duration(milliseconds: still ? 0 : 320),
                      curve: Curves.easeOutCubic,
                      height: (compact ? full * 0.76 : full) - _overlap,
                    ),
                    _Sheet(title: title, children: children),
                  ],
                ),
                // Last, so the sheet never covers the language choice.
                const PositionedDirectional(
                  top: 0,
                  end: 16,
                  child: SafeArea(
                    bottom: false,
                    child: LanguageToggle(onGreen: true),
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

class _Sheet extends StatelessWidget {
  const _Sheet({required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: HaqColors.brass,
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      boxShadow: [
        BoxShadow(
          color: Color(0x66031510),
          blurRadius: 24,
          offset: Offset(0, -6),
        ),
      ],
    ),
    child: Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 3),
      decoration: BoxDecoration(
        color: context.haq.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(29)),
      ),
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title case final title?) ...[
                Semantics(
                  header: true,
                  child: Text(title, style: context.text.headlineSmall),
                ),
                const SizedBox(height: 18),
              ],
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

class _Scene extends StatelessWidget {
  const _Scene();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth > size.maxHeight * 1.3;
      final unit = math.min(size.maxWidth, size.maxHeight) / 390;
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/welcome.webp',
            fit: BoxFit.cover,
            alignment: wide ? const Alignment(0, 0.3) : Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          Positioned(
            top: math.max(
              MediaQuery.paddingOf(context).top + 41 * unit,
              77 * unit,
            ),
            left: 24,
            right: 24,
            child: Column(
              children: [
                // The name is a wordmark, so it keeps its size.
                ExcludeSemantics(
                  excluding: !context.isUrdu,
                  child: Text(
                    'حق ساتھی',
                    textDirection: TextDirection.rtl,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: AppTheme.urduFont,
                      fontWeight: FontWeight.w700,
                      fontSize: 33 * unit,
                      height: 1.9,
                      letterSpacing: 0,
                      color: const Color(0xFFFFE9B8),
                      shadows: const [
                        Shadow(color: Color(0x99031510), blurRadius: 14),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: (context.isUrdu ? 8 : 2) * unit),
                if (!context.isUrdu)
                  Text(
                    'HaqSathi',
                    textScaler: TextScaler.noScaling,
                    style: context.text.titleMedium?.copyWith(
                      color: const Color(0xFFFFE9B8),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                Text(
                  context.l10n.heroLine,
                  textAlign: TextAlign.center,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                  style: context.text.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    shadows: const [
                      Shadow(color: Color(0xCC031510), blurRadius: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
