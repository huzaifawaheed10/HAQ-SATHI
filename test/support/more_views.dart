part of 'design_frames.dart';

/// More pages, dialogs and sheets that the design does not show: signing in,
/// the account, blocking and reports, and what the menus open.
final _moreViews = <DesignFrame>[
  for (final (what, ways) in const [
    ('by email', {AuthenticationProvider.email}),
    (
      'by email or phone',
      {
        AuthenticationProvider.google,
        AuthenticationProvider.facebook,
        AuthenticationProvider.phone,
        AuthenticationProvider.email,
      },
    ),
  ])
    DesignFrame(
      'S01 $what',
      const AuthenticationScreen(),
      account: null,
      overrides: () => FakePhoneSignIn().overrides(ways: ways),
    ),
  DesignFrame(
    'S01 only Google works',
    const AuthenticationScreen(),
    account: null,
    overrides: () =>
        FakePhoneSignIn().overrides(ways: {AuthenticationProvider.google}),
  ),
  DesignFrame(
    'Forgot password',
    const ForgotPasswordScreen(email: 'name@a.pk'),
    account: null,
    overrides: () => [
      ...FakeNetwork().overrides,
      ...FakePhoneSignIn().overrides(ways: {AuthenticationProvider.email}),
      emailSignInRepositoryProvider.overrideWithValue(FakeEmailSignIn()),
    ],
    open: _press('Send code', 'کوڈ بھیجیں'),
  ),
  DesignFrame(
    'S01 sign in by email',
    const AuthenticationScreen(),
    account: null,
    overrides: () =>
        FakePhoneSignIn().overrides(ways: {AuthenticationProvider.email}),
    open: (tester) async {
      for (final text in tester.widgetList<LinkedText>(
        find.byType(LinkedText),
      )) {
        if (text.onTap case [final open?]) return open();
      }
    },
  ),
  for (final (what, code) in const [
    ('a code was sent', null),
    ('the code is wrong', '482916'),
  ])
    DesignFrame(
      'S01 $what',
      const AuthenticationScreen(),
      account: null,
      overrides: () => [
        ...FakeNetwork().overrides,
        ...(FakePhoneSignIn()
              ..signInFails = AuthenticationFailureKind.wrongCode)
            .overrides(ways: waysWithPhone),
      ],
      open: (tester) async {
        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Synthetic Afridi');
        await tester.enterText(fields.at(1), '300 1234567');
        await tester.pump(const Duration(milliseconds: 500));
        await _press('Send code', 'کوڈ بھیجیں')(tester);
        await settle(tester);
        if (code == null) return;
        await tester.enterText(
          find.descendant(
            of: find.byType(CodeField),
            matching: find.byType(EditableText),
          ),
          code,
        );
        await tester.pump(const Duration(milliseconds: 500));
        await _press('^Continue', '^جاری رکھیں')(tester);
      },
    ),
  _over('S02', 'menu', [_menuOf(0)]),
  DesignFrame(
    'About you',
    const _SignedIn(AboutYouScreen()),
    overrides: () => [
      citizenProfileRepositoryProvider.overrideWithValue(
        FakeProfiles()..first = const CitizenProfile(),
      ),
    ],
  ),
  const DesignFrame('Consent text', ConsentTextScreen(), account: null),
  for (final (who, role, status) in const [
    ('citizen', AccountRole.citizen, null),
    ('lawyer', AccountRole.lawyer, LawyerApplicationStatus.suspended),
  ])
    DesignFrame(
      'Account of a suspended $who',
      const AccountScreen(),
      account: AccountStatus(
        role: role,
        isActive: status != null,
        lawyerStatus: status,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      ),
      overrides: () => [
        citizenSuspensionProvider.overrideWith((_) async => _why),
        suspensionReasonRepositoryProvider.overrideWithValue(_Reason()),
      ],
    ),
  for (final (who, account) in [
    ('citizen', eligibleCitizen),
    ('lawyer', verifiedLawyer),
  ]) ...[
    _settings(who, account, 'delete the account', [_deleteAccount]),
    _settings(who, account, 'delete for good', [
      _deleteAccount,
      _press('^Continue', '^جاری رکھیں'),
    ]),
  ],
  for (final (what, people) in const [
    (
      '',
      [
        BlockedPerson(
          userId: 'p1',
          name: 'Synthetic Muhammad Abdullah Khan Yousafzai',
        ),
        BlockedPerson(userId: 'p2'),
      ],
    ),
    (', nobody', <BlockedPerson>[]),
    (', not loaded', null),
  ])
    DesignFrame(
      'Blocked people$what',
      const BlockedPeopleScreen(),
      overrides: () => [
        safetyRepositoryProvider.overrideWithValue(_Safety(people)),
      ],
    ),
  _over('S10', 'block', [
    _menuOf(1),
    _press('^Block', '^بلاک کریں'),
  ], dialog: true),
  _over('S10', 'my request', [
    _menuOf(1),
    _press('^My request', '^میری درخواست'),
  ]),
  DesignFrame(
    'S10 cancel a request',
    const CitizenHistoryScreen(),
    overrides: () => _history(onlyOpen: true),
    open: (tester) => _doAll(tester, [
      _menuOf(0),
      _press('^Cancel request', '^درخواست منسوخ کریں'),
    ]),
  ),
  _over('S17', 'menu', [_menuOf(0)]),
  _over('S03', 'menu', [_menuOf(0)]),
  _over('S03', 'decline', [
    _press(r'^Decline$', r'^(انکار|مسترد) کریں$'),
  ], dialog: true),
  _over('S03', 'report a citizen, not filled in', [
    _menuOf(0),
    _press('^Report this person', '^اس شخص کی رپورٹ کریں'),
    _pressLast(FilledButton),
  ], dialog: true),
  _over('S04', 'remove the voice note', [
    _menuOf(0),
    _press('^Remove the voice note', '^صوتی پیغام ہٹائیں'),
  ], dialog: true),
  _over('S05', 'payments', [_menuOf(0), _press('^Payments', '^ادائیگیاں')]),
  _over('S05', 'average fee and courts', [
    _menuOf(0),
    _press('^Average fee', '^اوسط فیس'),
  ]),
  _over('S08', 'what to avoid', [
    _menuOf(0),
    _press('^What to avoid', '^ان کاموں سے بچیں'),
  ]),
  _over('S08', 'your rights', [
    _menuOf(0),
    _press('^Your rights', '^آپ کے حقوق'),
  ]),
  _citizens('S13 citizens', const []),
  _citizens('S13 suspend a citizen', [
    _press('^Suspend account', '^اکاؤنٹ معطل کریں'),
  ]),
  _citizens('S13 reinstate a citizen', [
    _press('^Reinstate account', '^اکاؤنٹ بحال کریں'),
  ]),
];

const _why = 'Synthetic reason: threats in several requests to lawyers.';

final _deleteAccount = _press('^Delete my account', '^میرا اکاؤنٹ حذف کریں');

/// The settings of [who], after [steps] on them.
DesignFrame _settings(
  String who,
  AccountStatus account, [
  String what = '',
  List<_Step> steps = const [],
]) => DesignFrame(
  what.isEmpty ? 'Settings of a $who' : 'Settings of a $who, $what',
  const SettingsScreen(),
  account: account,
  overrides: () => [
    citizenHistoryRepositoryProvider.overrideWithValue(_sharedCase()),
    accountDeletionRepositoryProvider.overrideWithValue(_Deletion()),
    _notices(NoticeKind.values),
  ],
  open: steps.isEmpty ? null : (tester) => _doAll(tester, steps),
);

/// The reports of page 13 about citizens, after [steps] on them.
DesignFrame _citizens(String name, List<_Step> steps) => DesignFrame(
  name,
  const AdminReportsScreen(),
  account: administrator,
  overrides: () => [
    for (final override in _adminFrame(null))
      if (!_sameProvider(
        override,
        citizenModerationRepositoryProvider.overrideWithValue(_Citizens()),
      ))
        override,
    citizenModerationRepositoryProvider.overrideWithValue(_Citizens()),
  ],
  open: (tester) => _doAll(tester, steps),
);

Future<void> _doAll(WidgetTester tester, List<_Step> steps) async {
  for (final step in steps) {
    await step(tester);
    // Long enough for a dialog or a sheet to open.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// Shows [page] once the session is restored, as the router does.
class _SignedIn extends ConsumerWidget {
  const _SignedIn(this.page);
  final Widget page;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(authenticationControllerProvider) is AuthenticationAuthenticated
      ? page
      : const SizedBox();
}

class _Reason implements SuspensionReasonRepository {
  @override
  Future<String?> reason(String owner) async => _why;
}

/// Nothing is deleted here.
class _Deletion implements AccountDeletionRepository {
  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Safety implements SafetyRepository {
  _Safety(this.people);
  final List<BlockedPerson>? people;

  @override
  Future<List<BlockedPerson>> blocked(String owner) async =>
      people ?? (throw const SafetyFailure(SafetyProblem.unconfirmed));

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Citizens implements CitizenModerationRepository {
  @override
  Future<List<CitizenReport>> reports(String admin) async => [
    CitizenReport(
      id: 'cr1',
      citizenName: 'Synthetic Afridi',
      lawyerName: 'Adv. Synthetic Muhammad Abdullah Khan Yousafzai',
      reason: 'Threats',
      details: 'Synthetic details: three angry messages in one evening.',
      open: true,
      createdAt: _now.subtract(const Duration(days: 1)),
    ),
  ];

  @override
  Future<List<SuspendedCitizen>> suspended(String admin) async => const [
    SuspendedCitizen(userId: 'c9', name: 'Synthetic Gul', reason: _why),
  ];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
