import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/settings/location_choice.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/external_app.dart';
import '../../../core/platform/phone_links.dart';
import '../../../core/platform/phone_location.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../../profile/data/supabase_citizen_profile_repository.dart';
import '../../profile/domain/citizen_profile.dart';
import '../../rights/data/bundled_rights_content_repository.dart';
import '../../rights/domain/rights_article.dart';
import '../../rights/presentation/article_sheet.dart';
import '../data/emergency_contact_store.dart';
import '../domain/helpline.dart';
import 'helplines_provider.dart';

/// The saved emergency contact from the citizen profile, or null when unset.
final emergencyContactProvider = FutureProvider.autoDispose<String?>((
  ref,
) async {
  final owner = ref.watch(signedInUserProvider);
  // Only whether it failed, so that a renewed session loads nothing again.
  final failed = ref.watch(
    authenticationControllerProvider.select(
      (auth) => auth is AuthenticationRecoverableFailure,
    ),
  );
  final store = ref.read(emergencyContactStoreProvider);
  Future<({String owner, String phone})?> kept() async {
    try {
      return await store.read();
    } catch (_) {
      return null;
    }
  }

  if (owner == null) {
    // A session that could not be renewed for want of internet is still this
    // person's phone. A guest has no contact.
    return failed ? (await kept())?.phone : null;
  }
  final saved = await kept();
  final mine = saved?.owner == owner ? saved!.phone : null;
  try {
    final profile = await ref
        .read(citizenProfileRepositoryProvider)
        .load(owner);
    final phone = profile.emergencyPhone?.trim() ?? '';
    try {
      await (phone.isEmpty ? store.clear() : store.write(owner, phone));
    } catch (_) {
      // The contact still shows; only the copy on the phone is missing.
    }
    return phone.isEmpty ? null : phone;
  } catch (_) {
    if (mine != null) return mine;
    rethrow;
  }
}, retry: (_, _) => null);

const _immediateSteps = <String>[
  "Ask for the officer's name, rank and police station.",
  'Ask what the specific charge or warrant is.',
  'Do *not* sign blank or unread papers (Art. 13).',
  'Insist on calling a family member or lawyer.',
];

const _recordItems = <String>[
  "The officer's name, rank and station",
  'Time and place of the stop',
  'What was said and who saw it',
];

const _avoidItems = <String>[
  'Do not run, push or fight.',
  'Do not sign blank or unread papers.',
  'Do not give false information.',
  'Do not offer money.',
];

// Urdu drafts of the three lists above, not yet reviewed.
const _immediateStepsUr = <String>[
  'افسر کا نام، عہدہ اور تھانہ پوچھیں۔',
  'پوچھیں کہ مخصوص الزام یا وارنٹ کیا ہے۔',
  'خالی یا بغیر پڑھے کاغذ پر دستخط *نہ* کریں (آرٹیکل 13)۔',
  'گھر کے کسی فرد یا وکیل کو فون کرنے پر اصرار کریں۔',
];

const _recordItemsUr = <String>[
  'افسر کا نام، عہدہ اور تھانہ',
  'روکے جانے کا وقت اور جگہ',
  'کیا کہا گیا اور کس کس نے دیکھا',
];

const _avoidItemsUr = <String>[
  'بھاگیں نہیں، دھکا نہ دیں اور لڑیں نہیں۔',
  'خالی یا بغیر پڑھے کاغذ پر دستخط نہ کریں۔',
  'غلط معلومات نہ دیں۔',
  'پیسوں کی پیشکش نہ کریں۔',
];

/// The articles the guide names (FR-12).
const _keyArticles = <(String no, String en, String ur)>[
  ('9', 'Security of person', 'شخص کی سلامتی'),
  ('10', 'Arrest and detention', 'گرفتاری اور نظربندی'),
  (
    '13',
    'Double punishment and self-incrimination',
    'دوہری سزا اور اپنے خلاف گواہی',
  ),
  ('14', 'Dignity and privacy of home', 'عزت اور گھر کی رازداری'),
];

/// S08 Emergency Guide. Steps are design text pending legal review. The sources
/// of the first helplines are in README.md.
class EmergencyGuideScreen extends ConsumerWidget {
  const EmergencyGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    return EntryPage(
      title: ur ? 'گرفتاری گائیڈ' : 'Arrest Guide',
      head: PageHead(
        tone: FieldTone.red,
        sheetAt: 224,
        object: const HeadObject('alarm', size: 194, top: 50, end: 6, air: 16),
        titleBelow: true,
        small: ur
            ? 'فوری اقدامات\n(پرسکون رہیں)'
            : 'Immediate Steps\n(Stay Calm)',
      ),
      languagePill: true,
      first: 20,
      gap: 24,
      chip: HaqChip(ur ? 'SOS موڈ' : 'SOS Mode'),
      action: HaqMenu([
        HaqMenuItem(
          HaqIcons.book,
          text.guideRights,
          () => _openSheet(context, const _RightsSheet()),
        ),
        HaqMenuItem(
          HaqIcons.block,
          text.guideAvoid,
          () => _openSheet(
            context,
            _Sheet(
              title: text.guideAvoid,
              child: HaqBullets(ur ? _avoidItemsUr : _avoidItems),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: const CitizenNavigation(selectedIndex: 1),
      children: [
        _Steps(ur ? _immediateStepsUr : _immediateSteps),
        HaqSection(
          title: text.guideSmsTitle,
          gap: 4,
          child: const _FamilyAlert(),
        ),
        HaqSection(title: text.guideHelplines, child: const _Helplines()),
        HaqSection(
          title: ur ? 'ریکارڈ رکھیں' : 'Keep a record',
          child: HaqBullets(ur ? _recordItemsUr : _recordItems),
        ),
        Text(
          text.guideDraft,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall!
              .copyWith(color: HaqPalette.of(context).mute),
        ),
      ],
    );
  }
}

/// What to do, one under the other. The word between *stars* is red.
class _Steps extends StatelessWidget {
  const _Steps(this.steps);
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final red = TextStyle(
      color: HaqPalette.of(context).redText,
      fontWeight: FontWeight.w800,
    );
    return HaqRows([
      for (final step in steps)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Text.rich(
            TextSpan(
              children: [
                for (final (part, words) in step.split('*').indexed)
                  TextSpan(text: words, style: part.isOdd ? red : null),
              ],
            ),
            style: texts.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
    ]);
  }
}

/// Whether another app opened the link. An app that is missing or fails is
/// said on the screen, never passed over.
Future<bool> _open(WidgetRef ref, Uri uri) async {
  try {
    return await ref.read(externalAppProvider)(uri);
  } catch (_) {
    return false;
  }
}

/// One SMS to a family member, with a link to where the phone is. The place is
/// read after the tap, goes into the message and is kept nowhere.
class _FamilyAlert extends ConsumerStatefulWidget {
  const _FamilyAlert();

  @override
  ConsumerState<_FamilyAlert> createState() => _FamilyAlertState();
}

class _FamilyAlertState extends ConsumerState<_FamilyAlert> {
  /// A number for one message. It is not saved anywhere.
  final _number = TextEditingController();
  late final PhoneLocation _location = ref.read(phoneLocationProvider);
  bool _locating = false;
  LocationProblem? _noPlace;
  bool _noSmsApp = false;

  @override
  void initState() {
    super.initState();
    _location;
  }

  @override
  void dispose() {
    if (_locating) unawaited(_location.cancel());
    _number.dispose();
    super.dispose();
  }

  Future<void> _send(String phone, {required bool withPlace}) async {
    final text = AppLocalizations.of(context);
    // In the language of the app, so that the family reads what the sender does.
    var message = text.emergencyFamilyMessage;
    setState(() {
      _noPlace = null;
      _noSmsApp = false;
      _locating = withPlace;
    });
    if (withPlace) {
      LocationProblem? problem;
      try {
        final place = await _location.read(search: const Duration(seconds: 10));
        final point =
            '${place.latitude.toStringAsFixed(5)},'
            '${place.longitude.toStringAsFixed(5)}';
        message +=
            '\n${text.emergencyFamilyPlace('https://maps.google.com/?q=$point')}';
      } on LocationUnavailable catch (error) {
        problem = error.problem;
      }
      if (!mounted) return;
      setState(() {
        _locating = false;
        _noPlace = problem;
      });
    }
    final opened = await _open(
      ref,
      Uri(
        scheme: 'sms',
        path: dialled(phone),
        query: 'body=${Uri.encodeComponent(message)}',
      ),
    );
    if (!opened && mounted) setState(() => _noSmsApp = true);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final contact = ref.watch(emergencyContactProvider);
    if (contact.isLoading) return const LinearProgressIndicator();

    final saved = contact.value;
    final typed = _number.text.trim();
    final phone =
        saved ??
        (typed.isNotEmpty && CitizenProfile.validPhone(typed) ? typed : null);
    final withPlace = ref.watch(useLocationProvider);
    final problem = _noSmsApp
        ? (ur
              ? 'ایس ایم ایس ایپ نہیں کھل سکی۔'
              : 'The SMS app could not be opened.')
        : switch (_noPlace) {
            LocationProblem.off => text.guideNoPlaceOff,
            LocationProblem.denied => text.guideNoPlaceDenied,
            LocationProblem.notFound => text.guideNoPlaceFound,
            null => null,
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (saved != null)
          HaqFact(text.guideContact, ur ? isolated(saved) : saved)
        else ...[
          if (contact.hasError) ...[
            Text(
              ur
                  ? 'ایمرجنسی رابطہ لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔'
                  : 'Your emergency contact could not be loaded. Try again.',
              style: texts.bodyMedium,
            ),
            const SizedBox(height: 8),
            // Loads the saved contact again, as the message asks.
            OutlinedButton(
              onPressed: () => ref.invalidate(emergencyContactProvider),
              child: Text(text.retry),
            ),
            const SizedBox(height: 10),
          ],
          LabeledField(
            label: text.guideFamilyNumber,
            child: TextField(
              enableIMEPersonalizedLearning: false,
              controller: _number,
              minLines: 1,
              maxLines: longestTyped,
              keyboardType: TextInputType.phone,
              inputFormatters: [noLineBreak],
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
        const SizedBox(height: 8),
        FilledButton.icon(
          style: haqKey(context, kind: KeyKind.danger, size: KeySize.large),
          onPressed: phone == null || _locating
              ? null
              : () => _send(phone, withPlace: withPlace),
          icon: const Icon(HaqIcons.message, size: 24),
          label: Text(
            _locating
                ? text.guideLocating
                : withPlace
                ? text.guideSendWithPlace
                : text.guideSend,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 5),
        if (problem != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              problem,
              style: texts.bodySmall!.copyWith(color: p.redText),
            ),
          ),
        ],
        // Only a citizen has a profile with a contact in it.
        if (saved == null &&
            !contact.hasError &&
            ref.watch(citizenOwnerProvider) != null) ...[
          const SizedBox(height: 8),
          LinkedText(
            text.guideSaveContact,
            onTap: [() => context.go(citizenProfilePath)],
          ),
        ],
      ],
    );
  }
}

/// Who helps, each with a button that opens the phone app.
class _Helplines extends ConsumerStatefulWidget {
  const _Helplines();

  @override
  ConsumerState<_Helplines> createState() => _HelplinesState();
}

class _HelplinesState extends ConsumerState<_Helplines> {
  /// The number that could not be dialled.
  String? _failed;

  Future<void> _call(String number) async {
    setState(() => _failed = null);
    final opened = await _open(ref, Uri(scheme: 'tel', path: number));
    if (!opened && mounted) setState(() => _failed = number);
  }

  /// The number in large letters and who answers below it.
  Widget _key(Helpline line) {
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final note = line.note(ur: ur);
    final small = texts.bodySmall!
        .copyWith(
          color: p.mute,
          height: ur ? null : 17 / 13,
          fontWeight: FontWeight.w500,
        )
        .apply(fontSizeDelta: -1.5);
    return OutlinedButton(
      style: haqKey(
        context,
        kind: KeyKind.quiet,
        size: KeySize.large,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      onPressed: () => _call(line.phone),
      child: Row(
        spacing: 10,
        children: [
          const Icon(HaqIcons.phone, size: 25),
          Expanded(
            child: DefaultTextStyle.merge(
              textAlign: TextAlign.start,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)
                        .guideCall(ur ? isolated(line.phone) : line.phone),
                    style: texts.titleMedium!
                        .copyWith(color: p.keyInk, height: ur ? null : 23 / 19)
                        .apply(fontSizeDelta: .5),
                  ),
                  Text(line.name(ur: ur), style: small),
                  if (note != null) Text(note, style: small),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final lines = ref.watch(helplinesProvider);
    final media = MediaQuery.of(context);
    // Two side by side, or one with large letters and on a narrow phone.
    final beside = media.textScaler.scale(16) > 18 || media.size.width < 360
        ? 1
        : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var at = 0; at < lines.length; at += beside)
          Padding(
            padding: EdgeInsets.only(top: at == 0 ? 0 : 14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (final line in lines.skip(at).take(beside))
                    Expanded(child: _key(line)),
                ],
              ),
            ),
          ),
        // The thickness of the last buttons.
        const SizedBox(height: 4),
        if (_failed case final number?) ...[
          const SizedBox(height: 10),
          HaqActionNotice(
            message: ur
                ? 'فون ایپ نہیں کھل سکی۔ $number خود ڈائل کریں۔'
                : 'The phone app could not be opened. Dial $number yourself.',
          ),
        ],
      ],
    );
  }
}

void _openSheet(BuildContext context, Widget sheet) => unawaited(
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => sheet,
  ),
);

class _Sheet extends StatelessWidget {
  const _Sheet({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: sheetMargins,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          child,
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(isUrduContext(context) ? 'بند کریں' : 'Close'),
          ),
        ],
      ),
    ),
  );
}

/// The articles behind the steps.
class _RightsSheet extends ConsumerStatefulWidget {
  const _RightsSheet();

  @override
  ConsumerState<_RightsSheet> createState() => _RightsSheetState();
}

class _RightsSheetState extends ConsumerState<_RightsSheet> {
  /// Whether the last article asked for is not in this build.
  bool _noArticle = false;

  Future<void> _openArticle(String no) async {
    setState(() => _noArticle = false);
    RightsArticle? article;
    try {
      final all = await ref.read(rightsContentRepositoryProvider).articles();
      article = all.where((a) => a.no == no).firstOrNull;
    } catch (_) {
      // Said below, as for an article that is not there.
    }
    if (!mounted) return;
    if (article == null) {
      setState(() => _noArticle = true);
    } else {
      showArticleSheet(context, ref, article);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return _Sheet(
      title: AppLocalizations.of(context).guideRights,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, (no, en, urdu)) in _keyArticles.indexed) ...[
            if (index > 0) const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => _openArticle(no),
              child: Text(
                ur ? 'آرٹیکل $no: $urdu' : 'Article $no: $en',
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (_noArticle) ...[
            const SizedBox(height: 8),
            HaqActionNotice(
              message: ur
                  ? 'یہ آرٹیکل ابھی اس ورژن میں شامل نہیں۔ یہ قانونی جائزے کا منتظر ہے۔'
                  : 'This article is not in this version yet. It is waiting for legal review.',
            ),
          ],
        ],
      ),
    );
  }
}
