import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/text/text_size.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/phone_links.dart' show dialled;
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../core/theme/haq_key.dart' show choiceKey;
import '../../../l10n/generated/app_localizations.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import '../domain/email_sign_in.dart';
import '../domain/mobile_number.dart';
import '../domain/oauth_attempt.dart';
import 'authentication_controller.dart';
import 'authentication_failure_message.dart';
import 'authentication_state.dart';
import 'code_field.dart';
import 'email_sign_in_controller.dart';
import 'mobile_number_field.dart';
import 'phone_sign_in_controller.dart';
import 'sign_in_check.dart';

part 'forgot_password_screen.dart';

/// How somebody joins. It only says what to open after the sign-in: the role
/// comes from the server, so "Admin" makes nobody an administrator.
enum _Role {
  citizen(HaqIcons.person, RegistrationIntent.citizen),
  lawyer(HaqIcons.briefcase, RegistrationIntent.lawyer),
  admin(HaqIcons.shield, null);

  const _Role(this.icon, this.intent);
  final IconData icon;
  final RegistrationIntent? intent;
}

/// What is still missing for a sign-in by email or phone.
enum _Missing {
  name,
  phone,
  rightPhone,
  codeSent,
  code,
  email,
  password,
  longerPassword,
}

/// S01 Sign Up: with an email address and a password, with a phone number and a
/// code by SMS, with Google or with Facebook. The last two go on in the browser.
class AuthenticationScreen extends ConsumerStatefulWidget {
  const AuthenticationScreen({super.key});

  @override
  ConsumerState<AuthenticationScreen> createState() =>
      _AuthenticationScreenState();
}

class _AuthenticationScreenState extends ConsumerState<AuthenticationScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _codeFocus = FocusNode();

  _Role? _choice;

  /// Chosen in place of the email address, where both are switched on.
  bool _usePhone = false;

  /// Somebody who has an account types no name and chooses no role.
  bool _registered = false;
  _Missing? _missing;

  /// Why Google or Facebook did not open.
  AuthenticationFailureKind? _notOpened;

  /// Shows how long the next code has to wait.
  Timer? _second;

  @override
  void dispose() {
    _second?.cancel();
    for (final it in [_name, _phone, _code, _email, _password]) {
      it.dispose();
    }
    for (final it in [
      _nameFocus,
      _phoneFocus,
      _codeFocus,
      _emailFocus,
      _passwordFocus,
    ]) {
      it.dispose();
    }
    super.dispose();
  }

  MobileNumber? get _number => MobileNumber.tryParse(_phone.text);

  Duration _wait(PhoneSignInState phone) => phone.sentTo == _number
      ? phone.waitAt(ref.read(oauthClockProvider)())
      : Duration.zero;

  /// Something was typed: what was wrong before is no longer said.
  void _typed() {
    setState(() => _missing = null);
    ref.read(phoneSignInProvider.notifier).forgetFailure();
    ref.read(emailSignInProvider.notifier).forgetFailure();
  }

  /// Email comes first, also while the server has not said what is on.
  bool _byEmail(Set<AuthenticationProvider>? ways) =>
      !_usePhone &&
      (ways == null || ways.contains(AuthenticationProvider.email));

  void _say(_Missing missing, FocusNode? field) {
    setState(() => _missing = missing);
    if (field?.hasFocus ?? false) {
      // Back may have closed the keyboard, and the field keeps the focus.
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } else {
      field?.requestFocus();
    }
  }

  Future<void> _sendCode() async {
    final number = _number;
    if (number == null) {
      _say(_Missing.rightPhone, _phoneFocus);
      return;
    }
    setState(() => _missing = null);
    await ref.read(phoneSignInProvider.notifier).sendCode(number);
    if (!mounted) return;
    final phone = ref.read(phoneSignInProvider);
    if (phone.failure != null || phone.sentTo != number) return;
    setState(_code.clear);
    _second?.cancel();
    _second = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {});
      if (_wait(ref.read(phoneSignInProvider)) == Duration.zero) timer.cancel();
    });
    // The boxes can take the focus after they are drawn as active.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocus.requestFocus();
    });
  }

  void _codeTyped(String code) {
    _typed();
    // The keyboard makes room for "Continue".
    if (code.length == CodeField.length) _codeFocus.unfocus();
  }

  Future<void> _continueByEmail(_Role role) async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (!_registered && name.isEmpty) return _say(_Missing.name, _nameFocus);
    if (!looksLikeEmail(email)) return _say(_Missing.email, _emailFocus);
    if (_password.text.isEmpty) {
      return _say(_Missing.password, _passwordFocus);
    }
    if (!_registered && _password.text.length < shortestPassword) {
      return _say(_Missing.longerPassword, _passwordFocus);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _missing = null);
    await ref
        .read(emailSignInProvider.notifier)
        .enter(
          email,
          _password.text,
          isNew: !_registered,
          name: _registered ? null : name,
          intent: _registered ? null : role.intent,
        );
  }

  Future<void> _forgotPassword() async {
    _typed();
    await context.push(forgotPasswordPath, extra: _email.text.trim());
    if (mounted) _typed();
  }

  Future<void> _continue(_Role role) async {
    if (_byEmail(ref.read(signInWaysProvider).value)) {
      return _continueByEmail(role);
    }
    final name = _name.text.trim();
    final number = _number;
    if (!_registered && name.isEmpty) return _say(_Missing.name, _nameFocus);
    if (number == null) return _say(_Missing.phone, _phoneFocus);
    if (ref.read(phoneSignInProvider).sentTo != number) {
      return _say(_Missing.codeSent, null);
    }
    if (_code.text.length < CodeField.length) {
      return _say(_Missing.code, _codeFocus);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _missing = null);
    await ref
        .read(phoneSignInProvider.notifier)
        .signIn(
          number,
          _code.text,
          name: _registered ? null : name,
          intent: _registered ? null : role.intent,
        );
  }

  Future<void> _open(
    AuthenticationProvider way,
    RegistrationIntent? intent,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _notOpened = null);
    final problem = await ref.read(signInCheckProvider)(way);
    if (!mounted) return;
    if (problem != null) {
      setState(() => _notOpened = problem);
      return;
    }
    await ref
        .read(authenticationControllerProvider.notifier)
        .signIn(way, intent: intent);
  }

  /// Shows the form without a name and a role. While Google is the only way, "Sign in" opens it.
  void _signIn() {
    final ways = ref.read(signInWaysProvider).value;
    if (ways != null && ways.length < 2 && !_byEmail(ways)) {
      unawaited(_open(AuthenticationProvider.google, null));
      return;
    }
    setState(() {
      _registered = true;
      _missing = null;
      _notOpened = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final auth = ref.watch(authenticationControllerProvider);
    final phone = ref.watch(phoneSignInProvider);
    final email = ref.watch(emailSignInProvider);
    final asked = ref.watch(signInWaysProvider);
    final ways = asked.value;
    final byEmail = _byEmail(ways);
    // Also when the server could not be asked.
    final both =
        asked.hasError ||
        (ways != null &&
            ways.contains(AuthenticationProvider.email) &&
            ways.contains(AuthenticationProvider.phone));
    // What is switched off is only shown where nothing else is there.
    final others = {
      for (final way in [
        AuthenticationProvider.google,
        AuthenticationProvider.facebook,
      ])
        if (ways == null ||
            !ways.contains(AuthenticationProvider.email) ||
            ways.contains(way))
          way,
    };
    final opening =
        auth is AuthenticationInProgress ||
        auth is AuthenticationInitializing ||
        auth is AuthenticationAuthenticated;
    final busy =
        opening || phone.busy || phone.verified || email.busy || email.done;
    // The choice of the last try, also after a restart of the app.
    final role =
        _choice ??
        switch (auth) {
          AuthenticationAwaitingProvider(intent: RegistrationIntent.lawyer) =>
            _Role.lawyer,
          _ => _Role.citizen,
        };
    final codeSent = phone.sentTo != null && phone.sentTo == _number;
    final large = MediaQuery.textScalerOf(context).scale(16) > 21;
    return EntryPage(
      title: text.appTitle,
      wordmark: true,
      languagePill: true,
      head: const PageHead(sheetAt: 292, scene: HeadScene.welcome),
      long: true,
      children: [
        const _Welcome(),
        if (!_registered) ...[
          _Roles(
            chosen: role,
            onChosen: busy ? null : (it) => setState(() => _choice = it),
          ),
          LabeledField(
            label: text.signUpName,
            child: TextField(
              enableIMEPersonalizedLearning: false,
              controller: _name,
              focusNode: _nameFocus,
              enabled: !busy,
              textCapitalization: TextCapitalization.words,
              minLines: 1,
              maxLines: longestTyped,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                LengthLimitingTextInputFormatter(_longestName),
                noLineBreak,
              ],
              style: _typedStyle(context),
              decoration: InputDecoration(
                hintText: text.signUpNameHint,
                contentPadding: _roomInside,
                prefixIcon: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 15,
                    end: _afterSign,
                  ),
                  child: Icon(
                    HaqIcons.person,
                    size: 21,
                    color: HaqPalette.of(context).ink,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(),
              ),
              onChanged: (_) => _typed(),
            ),
          ),
        ],
        if (both)
          _EmailOrPhone(
            phone: _usePhone,
            onChosen: busy
                ? null
                : (phone) {
                    _typed();
                    setState(() => _usePhone = phone);
                  },
          ),
        if (byEmail) ...[
          LabeledField(
            key: const ValueKey('email'),
            label: text.signUpEmail,
            child: _EmailField(
              controller: _email,
              focusNode: _emailFocus,
              enabled: !busy,
              onChanged: (_) => _typed(),
            ),
          ),
          LabeledField(
            key: const ValueKey('password'),
            label: text.signUpPassword,
            child: _PasswordField(
              controller: _password,
              focusNode: _passwordFocus,
              enabled: !busy,
              isNew: !_registered,
              onChanged: (_) => _typed(),
              onSubmitted: () => _continue(role),
            ),
          ),
          _Said(_emailMessage(text, email)),
          if (_registered)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: busy ? null : _forgotPassword,
                child: Text(text.forgotPassword),
              ),
            ),
        ] else ...[
          LabeledField(
            key: const ValueKey('phone'),
            label: text.signUpPhone,
            child: _PhoneField(
              controller: _phone,
              focusNode: _phoneFocus,
              enabled: !busy,
              wait: _wait(phone),
              sentBefore: codeSent,
              onChanged: (_) => _typed(),
              onSend: _sendCode,
            ),
          ),
          _Code(
            verified: phone.verified,
            field: CodeField(
              label: text.signUpCode,
              controller: _code,
              focusNode: _codeFocus,
              sent: codeSent,
              enabled: codeSent && !busy,
              onChanged: _codeTyped,
              onSubmitted: () => _continue(role),
            ),
            message: _phoneMessage(text, phone, ways, codeSent: codeSent),
          ),
        ],
        FilledButton(
          style: haqKey(context, size: KeySize.large),
          onPressed: busy ? null : () => _continue(role),
          child: Text(text.signUpContinue),
        ),
        if (others.isNotEmpty) ...[
          const _Or(),
          _Others(
            ways: others,
            onOpen: busy
                ? null
                : (way) => _open(way, _registered ? null : role.intent),
            message: _otherMessage(text, auth, opening: opening),
            onRetry:
                auth is AuthenticationRecoverableFailure && _notOpened == null
                ? ref
                      .read(authenticationControllerProvider.notifier)
                      .retryRestoration
                : null,
          ),
        ] else
          _Said(_otherMessage(text, auth, opening: opening)),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: LinkedText(
            _registered ? text.signUpNew : text.alreadySignIn,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium!
                .copyWith(color: HaqPalette.of(context).mute),
            onTap: [
              busy
                  ? null
                  : _registered
                  ? () => setState(() => _registered = false)
                  : _signIn,
            ],
          ),
        ),
        LinkedText(
          // With large letters the lines end elsewhere.
          large
              ? text.agreeByContinuing.replaceAll('\n', ' ')
              : text.agreeByContinuing,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall!
              .copyWith(color: HaqPalette.of(context).mute),
          onTap: [
            () => context.push(termsPath),
            () => context.push(privacyPolicyPath),
          ],
        ),
      ],
    );
  }

  /// The words under the password, and whether they are about a mistake.
  (String, bool)? _emailMessage(
    AppLocalizations text,
    EmailSignInState email,
  ) => switch ((_missing, email.failure)) {
    (_Missing.name, _) => (text.signUpNameFirst, true),
    (_Missing.email, _) => (text.signUpEmailWrong, true),
    (_Missing.password, _) => (text.signUpPasswordFirst, true),
    (_Missing.longerPassword, _) => (text.signUpPasswordShort, true),
    (_, final failure?) => (authenticationFailureMessage(failure, text), true),
    _ when email.busy => (text.signUpEntering, false),
    _ => null,
  };

  /// The words under the six boxes, and whether they are about a mistake.
  (String, bool)? _phoneMessage(
    AppLocalizations text,
    PhoneSignInState phone,
    Set<AuthenticationProvider>? ways, {
    required bool codeSent,
  }) {
    final setUp = ways?.contains(AuthenticationProvider.phone) ?? true;
    return switch ((_missing, phone.failure, phone.step)) {
      (_Missing.name, _, _) => (text.signUpNameFirst, true),
      (_Missing.phone, _, _) => (text.signUpPhoneFirst, true),
      (_Missing.rightPhone, _, _) => (text.signUpPhoneWrong, true),
      (_Missing.codeSent, _, _) => (
        setUp ? text.signUpSendFirst : text.authNotSetUp,
        true,
      ),
      (_Missing.code, _, _) => (text.signUpCodeMissing, true),
      (_, final failure?, _) => (
        authenticationFailureMessage(failure, text),
        true,
      ),
      (_, _, PhoneSignInStep.checking) => (text.signUpChecking, false),
      _ when phone.verified => (text.checkingAccount, false),
      _ when codeSent => (text.signUpSent, false),
      // Said before anybody types a number in vain.
      _ when !setUp => (text.authNotSetUp, false),
      _ => null,
    };
  }

  /// The words under Google and Facebook.
  (String, bool)? _otherMessage(
    AppLocalizations text,
    AuthenticationState auth, {
    required bool opening,
  }) => switch ((_notOpened, auth)) {
    (final problem?, _) => (authenticationFailureMessage(problem, text), true),
    (_, AuthenticationRecoverableFailure(:final failure)) => (
      authenticationFailureMessage(failure, text),
      true,
    ),
    (_, AuthenticationAuthenticated()) => (text.checkingAccount, false),
    _ when opening => (text.openingProvider, false),
    _ => null,
  };
}

/// As in the profile.
const _longestName = 120;

/// Larger than in the other fields, which are for more words.
TextStyle _typedStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyLarge!
        .copyWith(fontWeight: FontWeight.w600)
        .apply(fontSizeDelta: 1);

const _roomInside = EdgeInsets.symmetric(horizontal: 15, vertical: 14);

/// From a sign in a field to what is typed. Material adds 4 dp to it.
const _afterSign = 4.0;

/// What the app is for, in both languages. It opens Ask Rights, which needs no
/// account.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return MergeSemantics(
      child: Semantics(
        header: true,
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push(citizenRightsPath),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  text.signUpTitle,
                  style: texts.headlineSmall!.copyWith(
                    height: urdu ? null : 32 / 26,
                  ),
                ),
                Directionality(
                  textDirection: urdu ? TextDirection.ltr : TextDirection.rtl,
                  child: Text(
                    text.signUpOther,
                    locale: Locale(urdu ? 'en' : 'ur'),
                    style: TextStyle(
                      fontFamily: urdu ? AppTheme.textFont : AppTheme.urduFont,
                      fontSize: urdu ? 15 : 17,
                      height: urdu ? 22 / 15 : 28 / 17,
                      fontWeight: urdu ? FontWeight.w600 : FontWeight.w400,
                      color: HaqPalette.of(context).green,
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

/// Citizen, lawyer or administrator. With large letters they stand under each
/// other.
class _Roles extends StatelessWidget {
  const _Roles({required this.chosen, required this.onChosen});
  final _Role chosen;
  final ValueChanged<_Role>? onChosen;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final tall = MediaQuery.textScalerOf(context).scale(16) > 21;
    final keys = [
      for (final role in _Role.values)
        MergeSemantics(
          child: Semantics(
            selected: role == chosen,
            child: OutlinedButton(
              onPressed: switch (onChosen) {
                final choose? => () => choose(role),
                null => null,
              },
              style:
                  choiceKey(
                    context,
                    chosen: role == chosen,
                    size: KeySize.normal,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ).copyWith(
                    minimumSize: WidgetStatePropertyAll(
                      Size(48, tall ? 52 : 70),
                    ),
                  ),
              child: Flex(
                direction: tall ? Axis.horizontal : Axis.vertical,
                mainAxisSize: MainAxisSize.min,
                spacing: tall ? 10 : 5,
                children: [
                  Icon(role.icon, size: 24),
                  Flexible(
                    child: Text(
                      switch (role) {
                        _Role.citizen => text.citizenChoice,
                        _Role.lawyer => text.lawyerChoice,
                        _Role.admin => text.adminChoice,
                      },
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize:
                            Theme.of(context).textTheme.labelLarge!.fontSize! -
                            1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
    return tall
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: keys,
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [for (final key in keys) Expanded(child: key)],
          );
  }
}

/// Email or phone, where both are switched on.
class _EmailOrPhone extends StatelessWidget {
  const _EmailOrPhone({required this.phone, required this.onChosen});
  final bool phone;
  final ValueChanged<bool>? onChosen;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    Widget key(String label, {required bool isPhone}) => MergeSemantics(
      child: Semantics(
        selected: phone == isPhone,
        child: OutlinedButton(
          style: choiceKey(context, chosen: phone == isPhone),
          onPressed: switch (onChosen) {
            final choose? => () => choose(isPhone),
            null => null,
          },
          child: Text(label),
        ),
      ),
    );
    return HaqKeyPair(
      key(text.signUpEmail, isPhone: false),
      key(text.signUpPhone, isPhone: true),
      from: 320,
    );
  }
}

Widget _sign(BuildContext context, IconData icon) => Padding(
  padding: const EdgeInsets.only(left: 15, right: _afterSign),
  child: Icon(icon, size: 21, color: HaqPalette.of(context).ink),
);

class _EmailField extends StatelessWidget {
  const _EmailField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final ValueChanged<String> onChanged;

  // An address is read from the left, also in Urdu.
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: TextField(
      enableIMEPersonalizedLearning: false,
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [
        LengthLimitingTextInputFormatter(254),
        FilteringTextInputFormatter.deny(RegExp(r'\s')),
      ],
      style: _typedStyle(context),
      decoration: InputDecoration(
        // Large letters get smaller before the example would break.
        hint: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'name@example.com',
            style: Theme.of(context).textTheme.bodyLarge!
                .apply(color: HaqPalette.of(context).mute),
          ),
        ),
        contentPadding: _roomInside,
        prefixIcon: _sign(context, Icons.mail_outline),
        prefixIconConstraints: const BoxConstraints(),
      ),
      onChanged: onChanged,
    ),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.isNew,
    required this.onChanged,
    required this.onSubmitted,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool isNew;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        enableIMEPersonalizedLearning: false,
        controller: widget.controller,
        focusNode: widget.focusNode,
        enabled: widget.enabled,
        obscureText: !_shown,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.done,
        autofillHints: [
          widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
        ],
        autocorrect: false,
        enableSuggestions: false,
        // The server takes no longer one.
        inputFormatters: [LengthLimitingTextInputFormatter(72)],
        style: _typedStyle(context),
        decoration: InputDecoration(
          hintText: widget.isNew ? text.signUpPasswordHint : null,
          contentPadding: _roomInside,
          prefixIcon: _sign(context, HaqIcons.lock),
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: IconButton(
            tooltip: _shown ? text.signUpHidePassword : text.signUpShowPassword,
            icon: Icon(
              _shown
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 22,
            ),
            onPressed: () => setState(() => _shown = !_shown),
          ),
        ),
        onChanged: widget.onChanged,
        onSubmitted: (_) => widget.onSubmitted(),
      ),
    );
  }
}

/// +92, the number, and the button for the code.
class _PhoneField extends StatelessWidget {
  const _PhoneField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.wait,
    required this.sentBefore,
    required this.onChanged,
    required this.onSend,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;

  /// Until the next code can be asked for.
  final Duration wait;

  /// Whether a code went to this number.
  final bool sentBefore;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _fit(context, box.maxWidth));

  /// The whole number can always be seen: with large letters the button goes
  /// below, and if that is not enough, the digits get a little smaller.
  Widget _fit(BuildContext context, double width) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final send = _SendKey(
      wait: wait,
      sentBefore: sentBefore,
      onSend: enabled ? onSend : null,
    );
    final typed = _typedStyle(context);
    double line(String words, TextStyle style) =>
        textSize(context, words, style).line;
    final digits = line('+92', typed) + line(_example, typed);
    final button = [text.signUpSend, text.signUpSendAgain]
        .map((label) => line(label, Theme.of(context).textTheme.labelLarge!))
        .reduce(math.max);
    // The field has 15 dp at each side, and 8 dp after +92.
    final room = width - 15 - 8 - 15;
    final beside =
        MediaQuery.textScalerOf(context).scale(16) <= 21 &&
        digits <= room - button - 26;
    final smaller = math.min(1.0, (room - 2) / digits);
    final style = typed.apply(fontSizeFactor: smaller);
    final field = TextField(
      enableIMEPersonalizedLearning: false,
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [MobileNumberFormatter()],
      style: style,
      decoration: InputDecoration(
        hintText: _example,
        hintStyle: Theme.of(context).textTheme.bodyLarge!
            .apply(color: p.mute, fontSizeFactor: smaller),
        contentPadding: _roomInside,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 15, right: _afterSign),
          child: Text('+92', style: style.copyWith(color: p.mute)),
        ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: beside
            ? Padding(
                padding: const EdgeInsets.only(left: 8, right: 6, bottom: 4),
                child: send,
              )
            : null,
        suffixIconConstraints: const BoxConstraints(),
      ),
      onChanged: onChanged,
      onSubmitted: (_) => onSend(),
    );
    // A number is read from the left, also in Urdu.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Directionality(textDirection: TextDirection.ltr, child: field),
        if (!beside) send,
      ],
    );
  }

  static const _example = '3XX XXXXXXX';
}

/// Sends a code, the next one after a [wait].
class _SendKey extends StatelessWidget {
  const _SendKey({
    required this.wait,
    required this.sentBefore,
    required this.onSend,
  });
  final Duration wait;
  final bool sentBefore;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final seconds = (wait.inMilliseconds / 1000).ceil();
    return OutlinedButton(
      onPressed: wait == Duration.zero ? onSend : null,
      style: haqKey(
        context,
        kind: KeyKind.quiet,
        size: KeySize.small,
        padding: const EdgeInsets.symmetric(horizontal: 13),
      ),
      child: Text(
        wait > Duration.zero
            ? '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}'
            : sentBefore
            ? text.signUpSendAgain
            : text.signUpSend,
      ),
    );
  }
}

/// The six boxes with their name, and under them what there is to say.
class _Code extends StatelessWidget {
  const _Code({
    required this.verified,
    required this.field,
    required this.message,
  });
  final bool verified;
  final Widget field;
  final (String, bool)? message;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final label = Theme.of(context).textTheme.labelMedium!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            ExcludeSemantics(
              child: Text(
                text.signUpCode,
                style: label.copyWith(color: p.mute),
              ),
            ),
            if (verified)
              Text(
                text.signUpVerified,
                style: label.copyWith(
                  color: p.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        field,
        _Said(message),
      ],
    );
  }
}

/// A message for the page, which a screen reader says when it comes.
class _Said extends StatelessWidget {
  const _Said(this.message);

  /// Its words, and whether they are about a mistake.
  final (String, bool)? message;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: switch (message) {
        null => const SizedBox(width: double.infinity),
        (final words, final wrong) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            words,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              color: wrong ? p.redText : p.mute,
              fontWeight: wrong ? FontWeight.w600 : null,
            ),
          ),
        ),
      },
    );
  }
}

/// "or", between two lines.
class _Or extends StatelessWidget {
  const _Or();

  @override
  Widget build(BuildContext context) => Row(
    spacing: 14,
    children: [
      const Expanded(child: HaqLine()),
      Semantics(
        // For itself, without the lines.
        container: true,
        child: Text(
          AppLocalizations.of(context).signUpOr,
          style: Theme.of(context).textTheme.bodySmall!
              .copyWith(color: HaqPalette.of(context).mute),
        ),
      ),
      const Expanded(child: HaqLine()),
    ],
  );
}

/// Google and Facebook, and why one of them did not open.
class _Others extends StatelessWidget {
  const _Others({
    required this.ways,
    required this.onOpen,
    required this.message,
    required this.onRetry,
  });
  final Set<AuthenticationProvider> ways;
  final ValueChanged<AuthenticationProvider>? onOpen;
  final (String, bool)? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    Widget key(AuthenticationProvider way, String name, String logo) =>
        OutlinedButton(
          onPressed: switch (onOpen) {
            final open? => () => open(way),
            null => null,
          },
          style: haqKey(
            context,
            kind: KeyKind.quiet,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              ExcludeSemantics(
                child: Image.asset(
                  'assets/images/$logo.png',
                  width: 24,
                  height: 24,
                ),
              ),
              Flexible(child: Text(name)),
            ],
          ),
        );
    final google = key(
      AuthenticationProvider.google,
      text.signUpGoogle,
      'google',
    );
    final facebook = key(
      AuthenticationProvider.facebook,
      text.signUpFacebook,
      'facebook',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ways.length > 1)
          HaqKeyPair(google, facebook, from: 320)
        else if (ways.contains(AuthenticationProvider.google))
          google
        else
          facebook,
        _Said(message),
        if (onRetry case final retry?)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: HaqSmallButton(text.retry, onPressed: retry),
            ),
          ),
      ],
    );
  }
}
