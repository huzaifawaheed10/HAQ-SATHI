import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/session.dart';
import 'auth_frame.dart';
import 'session_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  AccountRole _role = AccountRole.citizen;
  bool _register = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(settingsProvider).registerAsLawyer) _role = AccountRole.lawyer;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Choosing Lawyer only opens the application form after sign-in. It never
  /// grants a role; the server decides that.
  Future<void> _rememberRole() => ref
      .read(settingsProvider.notifier)
      .setRegisterAsLawyer(_role == AccountRole.lawyer);

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = ref.read(authRepositoryProvider);
    final email = _email.text.trim();
    if (!_register) {
      await auth.signInWithEmail(email, _password.text);
      return;
    }
    await _rememberRole();
    // A new account is signed in at once and the router moves on.
    await auth.signUpWithEmail(email, _password.text, _name.text.trim());
  }

  Future<void> _reset() async {
    final l = context.l10n;
    final email = _email.text.trim();
    if (!email.contains('@')) return showMessage(context, l.enterEmailFirst);
    await ref.read(authRepositoryProvider).sendPasswordReset(email);
    if (mounted) showMessage(context, l.resetSent);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.haq;
    return PopScope(
      canPop: !_register,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _register = false);
      },
      child: AuthFrame(
        compact: _register,
        children: [
          if (!_register)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                l.pashtoWelcome,
                textAlign: TextAlign.center,
                style: context.text.titleLarge?.copyWith(
                  color: HaqColors.magenta,
                ),
              ),
            ),
          _ModeTabs(
            register: _register,
            onChanged: (register) => setState(() => _register = register),
          ),
          const SizedBox(height: 18),
          AsyncView(
            value: ref.watch(signInMethodsProvider),
            onRetry: () => ref.invalidate(signInMethodsProvider),
            builder: (available) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_register) ...[
                  FieldLabel(l.joinAs),
                  const SizedBox(height: 6),
                  _RoleCards(
                    lawyer: _role == AccountRole.lawyer,
                    onChanged: (lawyer) => setState(
                      () => _role = lawyer
                          ? AccountRole.lawyer
                          : AccountRole.citizen,
                    ),
                  ),
                  if (_role == AccountRole.lawyer)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        l.lawyerSignUpNote,
                        style: context.text.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 18),
                ],
                if (available.email) _emailForm(context),
                if (available.email && available.social.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(child: Divider(color: c.line)),
                        Text(l.orDivider, style: context.text.bodySmall),
                        Expanded(child: Divider(color: c.line)),
                      ],
                    ),
                  ),
                for (final provider in available.social)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SocialButton(
                      provider,
                      onPressed: () async {
                        if (_register) await _rememberRole();
                        await ref
                            .read(authRepositoryProvider)
                            .signInWithProvider(provider);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_register)
            Text(l.phonePromise, style: context.text.bodySmall)
          else
            const _GuestCard(),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: c.mute,
                textStyle: context.text.labelMedium,
              ),
              onPressed: () => context.push('/privacy'),
              child: Text(l.readPolicy),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emailForm(BuildContext context) {
    final l = context.l10n;
    return AutofillGroup(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            if (_register)
              LabeledField(
                // Keyed so a field never inherits another field's state.
                key: const ValueKey('fullName'),
                label: l.fullName,
                icon: LucideIcons.userRound,
                controller: _name,
                maxLength: 120,
                autofillHints: const [AutofillHints.name],
                validator: (value) => value.isEmpty ? l.required : null,
              ),
            LabeledField(
              key: const ValueKey('email'),
              label: l.email,
              icon: LucideIcons.mail,
              controller: _email,
              ltr: true,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (value) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(value)
                  ? null
                  : l.invalidEmail,
            ),
            LabeledField(
              key: const ValueKey('password'),
              label: l.password,
              icon: LucideIcons.lockKeyhole,
              controller: _password,
              ltr: true,
              obscure: true,
              autofillHints: [
                _register ? AutofillHints.newPassword : AutofillHints.password,
              ],
              validator: (value) => value.length < 8 ? l.passwordRule : null,
            ),
            if (!_register)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => runAction(context, _reset),
                  child: Text(l.forgotPassword),
                ),
              ),
            ActionButton(
              _register ? l.createAccount : l.signIn,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Help without an account stays one tap away: someone may be in trouble now.
class _GuestCard extends ConsumerWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) => PressScale(
    child: Material(
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [Color(0xFF0B3A2C), Color(0xFF1F7052)],
          ),
        ),
        child: InkWell(
          onTap: () => runAction(context, () async {
            await ref.read(settingsProvider.notifier).setGuest(true);
            if (context.mounted) context.go('/rights');
          }),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              spacing: 12,
              children: [
                const Icon(
                  LucideIcons.bookOpenText,
                  color: HaqColors.brass,
                  size: 26,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.continueGuest,
                        style: context.text.titleSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        context.l10n.guestBody,
                        style: context.text.bodySmall?.copyWith(
                          color: const Color(0xFFD5E8DF),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  context.isUrdu
                      ? LucideIcons.arrowLeft
                      : LucideIcons.arrowRight,
                  color: HaqColors.brass,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Sign in and Create account side by side, with a green slider behind.
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.register, required this.onChanged});

  final bool register;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final time = Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 260,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.mint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: time,
                curve: Curves.easeOutCubic,
                alignment: register
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: HaqColors.green,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (value, label) in [
                  (false, context.l10n.signIn),
                  (true, context.l10n.createAccount),
                ])
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: register == value,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(value),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: context.text.titleSmall?.copyWith(
                              color: register == value
                                  ? Colors.white
                                  : c.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCards extends StatelessWidget {
  const _RoleCards({required this.lawyer, required this.onChanged});

  final bool lawyer;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final still = MediaQuery.disableAnimationsOf(context);
    return Row(
      spacing: 10,
      children: [
        for (final (value, icon, label) in [
          (false, LucideIcons.userRound, context.l10n.roleCitizen),
          (true, LucideIcons.scale, context.l10n.roleLawyer),
        ])
          Expanded(
            child: Semantics(
              button: true,
              selected: lawyer == value,
              child: GestureDetector(
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: still ? 0 : 180),
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: lawyer == value ? c.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: lawyer == value ? HaqColors.brass : c.line,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      Icon(
                        icon,
                        size: 22,
                        color: lawyer == value ? c.accent : c.mute,
                      ),
                      Flexible(
                        child: Text(
                          label,
                          style: context.text.titleSmall?.copyWith(
                            color: lawyer == value ? c.ink : c.mute,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Provider buttons use the official marks and wording. Google requires its
/// own colours, so these stay light in dark mode too.
class _SocialButton extends StatelessWidget {
  const _SocialButton(this.provider, {required this.onPressed});

  final SocialProvider provider;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    final (image, label) = switch (provider) {
      SocialProvider.google => (
        'assets/images/google.png',
        context.l10n.continueGoogle,
      ),
      SocialProvider.facebook => (
        'assets/images/facebook.png',
        context.l10n.continueFacebook,
      ),
    };
    return PressScale(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1F1F1F),
          side: const BorderSide(color: Color(0xFF747775)),
          textStyle: context.text.labelLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        onPressed: () => runAction(context, onPressed),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            Image.asset(image, height: 20, excludeFromSemantics: true),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AuthFrame(
      title: l.newPassword,
      compact: true,
      children: [
        Form(
          key: _form,
          child: LabeledField(
            label: l.newPassword,
            icon: LucideIcons.lockKeyhole,
            hint: l.passwordRule,
            controller: _password,
            obscure: true,
            ltr: true,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => value.length < 8 ? l.passwordRule : null,
          ),
        ),
        const SizedBox(height: 16),
        ActionButton(
          l.save,
          onPressed: () async {
            if (!_form.currentState!.validate()) return;
            await ref
                .read(authRepositoryProvider)
                .setNewPassword(_password.text);
            if (context.mounted) {
              showMessage(context, l.saved);
              context.go('/');
            }
          },
        ),
      ],
    );
  }
}
