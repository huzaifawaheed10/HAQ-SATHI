part of 'authentication_screen.dart';

/// A new password with a code from an email. After that the person is signed
/// in.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});

  /// What was typed on the page before.
  final String email;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _codeFocus = FocusNode();
  final _passwordFocus = FocusNode();
  _Missing? _missing;

  /// Shows how long the next code has to wait.
  late final Timer _second;

  @override
  void initState() {
    super.initState();
    _second = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _second.cancel();
    for (final it in [_email, _code, _password]) {
      it.dispose();
    }
    for (final it in [_emailFocus, _codeFocus, _passwordFocus]) {
      it.dispose();
    }
    super.dispose();
  }

  void _typed() {
    setState(() => _missing = null);
    ref.read(emailSignInProvider.notifier).forgetFailure();
  }

  void _say(_Missing missing, FocusNode field) {
    setState(() => _missing = missing);
    field.requestFocus();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!looksLikeEmail(email)) return _say(_Missing.email, _emailFocus);
    FocusManager.instance.primaryFocus?.unfocus();
    _typed();
    final before = ref.read(emailSignInProvider).sentAt;
    await ref.read(emailSignInProvider.notifier).sendCode(email);
    if (!mounted || ref.read(emailSignInProvider).sentAt == before) return;
    _code.clear();
  }

  Future<void> _save() async {
    if (_code.text.length < 6) return _say(_Missing.code, _codeFocus);
    if (_password.text.length < shortestPassword) {
      return _say(_Missing.longerPassword, _passwordFocus);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _typed();
    await ref
        .read(emailSignInProvider.notifier)
        .enter(
          _email.text.trim(),
          _password.text,
          isNew: false,
          code: _code.text,
        );
  }

  (String, bool)? _message(
    AppLocalizations text,
    EmailSignInState state, {
    required bool sent,
    required Duration age,
  }) => switch ((_missing, state.failure)) {
    (_Missing.email, _) => (text.signUpEmailWrong, true),
    (_Missing.code, _) => (text.forgotCodeMissing, true),
    (_Missing.longerPassword, _) => (text.signUpPasswordShort, true),
    // The server gives the same answer to both. It keeps a code for an hour.
    (_, AuthenticationFailureKind.wrongCode) => (
      age >= const Duration(hours: 1)
          ? text.forgotCodeOld
          : text.forgotCodeWrong,
      true,
    ),
    (_, AuthenticationFailureKind.unexpected) when !sent => (
      text.forgotNotSent,
      true,
    ),
    (_, final failure?) => (authenticationFailureMessage(failure, text), true),
    _ when state.busy => (text.loading, false),
    _ when sent => (text.forgotSent, false),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(emailSignInProvider);
    final busy = state.busy || state.done;
    final sent = state.sentTo != null && state.sentTo == _email.text.trim();
    final now = ref.read(oauthClockProvider)();
    return EntryPage(
      title: text.forgotTitle,
      showBackButton: true,
      long: true,
      children: [
        Text(text.forgotWhat),
        LabeledField(
          label: text.signUpEmail,
          child: _EmailField(
            controller: _email,
            focusNode: _emailFocus,
            enabled: !busy,
            onChanged: (_) => _typed(),
          ),
        ),
        _SendKey(
          wait: sent ? waitForCode(state.sentAt, now) : Duration.zero,
          sentBefore: sent,
          onSend: busy ? null : _send,
        ),
        if (sent) ...[
          LabeledField(
            label: text.forgotCode,
            // Digits are read from the left, also in Urdu.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                enableIMEPersonalizedLearning: false,
                controller: _code,
                focusNode: _codeFocus,
                enabled: !busy,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  // Urdu digits too.
                  TextInputFormatter.withFunction((_, typed) {
                    final digits = dialled(typed.text).replaceAll('+', '');
                    if (digits == typed.text) return typed;
                    return TextEditingValue(
                      text: digits,
                      selection: TextSelection.collapsed(offset: digits.length),
                    );
                  }),
                  LengthLimitingTextInputFormatter(8),
                ],
                style: _typedStyle(context),
                decoration: const InputDecoration(contentPadding: _roomInside),
                onChanged: (_) => _typed(),
              ),
            ),
          ),
          LabeledField(
            label: text.forgotNew,
            child: _PasswordField(
              controller: _password,
              focusNode: _passwordFocus,
              enabled: !busy,
              isNew: true,
              onChanged: (_) => _typed(),
              onSubmitted: _save,
            ),
          ),
        ],
        _Said(
          _message(
            text,
            state,
            sent: sent,
            age: now.difference(state.sentAt ?? now),
          ),
        ),
        if (sent)
          FilledButton(
            style: haqKey(context, size: KeySize.large),
            onPressed: busy ? null : _save,
            child: Text(text.forgotSave),
          ),
      ],
    );
  }
}
