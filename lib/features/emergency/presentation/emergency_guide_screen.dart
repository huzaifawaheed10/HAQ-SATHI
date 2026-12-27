import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/not_government_notice.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/platform/external_app.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../../profile/data/supabase_citizen_profile_repository.dart';
import '../../profile/domain/citizen_profile.dart';
import '../../rights/data/bundled_rights_content_repository.dart';
import '../../rights/domain/rights_article.dart';
import '../../rights/presentation/article_sheet.dart';
import '../data/emergency_contact_store.dart';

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
  'Do not sign blank or unread papers (Art. 13).',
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
  'خالی یا بغیر پڑھے کاغذ پر دستخط نہ کریں (آرٹیکل 13)۔',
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
/// of the helpline numbers are in docs/review/helplines.md.
class EmergencyGuideScreen extends ConsumerStatefulWidget {
  const EmergencyGuideScreen({super.key});

  @override
  ConsumerState<EmergencyGuideScreen> createState() =>
      _EmergencyGuideScreenState();
}

class _EmergencyGuideScreenState extends ConsumerState<EmergencyGuideScreen> {
  String? _smsError;
  String? _callError;

  /// A guest's number for one message. It is not saved anywhere.
  final _number = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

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

  /// Whether another app opened the link. An app that is missing or fails is
  /// said on the screen, never passed over.
  Future<bool> _open(Uri uri) async {
    try {
      return await ref.read(externalAppProvider)(uri);
    } catch (_) {
      return false;
    }
  }

  Future<void> _sendFamilyAlert(String phone) async {
    final ur = isUrduContext(context);
    setState(() => _smsError = null);
    // In the language of the app, so that the family reads what the sender does.
    final message = AppLocalizations.of(context).emergencyFamilyMessage;
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      query: 'body=${Uri.encodeComponent(message)}',
    );
    final opened = await _open(uri);
    if (!opened && mounted) {
      setState(() {
        _smsError = ur
            ? 'ایس ایم ایس ایپ نہیں کھل سکی۔'
            : 'The SMS app could not be opened.';
      });
    }
  }

  Future<void> _call(String number) async {
    final ur = isUrduContext(context);
    setState(() => _callError = null);
    final opened = await _open(Uri(scheme: 'tel', path: number));
    if (!opened && mounted) {
      setState(() {
        _callError = ur
            ? 'فون ایپ نہیں کھل سکی۔ $number خود ڈائل کریں۔'
            : 'The phone app could not be opened. Dial $number yourself.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final contact = ref.watch(emergencyContactProvider);
    final guest = ref.watch(
      authenticationControllerProvider,
    ) is AuthenticationUnauthenticated;

    return EntryPage(
      title: ur ? 'ایمرجنسی گائیڈ' : 'Emergency Guide',
      compactHeader: true,
      brandedAppBar: true,
      header: EntryScreenHeader.urgent(
        title: ur ? 'گرفتاری گائیڈ' : 'Arrest Guide',
        pill: ur ? 'SOS موڈ' : 'SOS Mode',
      ),
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 1),
      children: [
        HaqDraftBanner(
          note: ur
              ? 'یہ اقدامات اور ان کا اردو ترجمہ مسودہ ہیں۔'
              : 'These steps and their Urdu are drafts.',
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ur
                    ? 'فوری اقدامات (پرسکون رہیں)'
                    : 'Immediate Steps (Stay Calm)',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _Bullets(ur ? _immediateStepsUr : _immediateSteps),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ur ? 'ریکارڈ رکھیں' : 'Keep a record',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _Bullets(ur ? _recordItemsUr : _recordItems),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ur ? 'ان کاموں سے بچیں' : 'What to avoid',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _Bullets(ur ? _avoidItemsUr : _avoidItems),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ur ? 'آپ کے حقوق' : 'Your rights',
                style: theme.textTheme.titleMedium,
              ),
              for (final (no, en, urdu) in _keyArticles) ...[
                const SizedBox(height: 8),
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
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ur ? 'خاندان کو الرٹ' : 'Family alert',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (guest) ...[
                TextField(
                  enableIMEPersonalizedLearning: false,
                  controller: _number,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: ur
                        ? 'گھر والے کا فون نمبر'
                        : "A family member's number",
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: HaqPalette.urgentRed,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      _number.text.trim().isEmpty ||
                          !CitizenProfile.validPhone(_number.text)
                      ? null
                      : () => _sendFamilyAlert(_number.text.trim()),
                  child: Text(ur ? 'SMS کھولیں' : 'Open Pre-Filled SMS'),
                ),
              ] else
                contact.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ur
                            ? 'ایمرجنسی رابطہ لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔'
                            : 'Your emergency contact could not be loaded. Try again.',
                      ),
                      const SizedBox(height: 8),
                      // Loads the saved contact again, as the message asks.
                      OutlinedButton(
                        onPressed: () =>
                            ref.invalidate(emergencyContactProvider),
                        child: Text(AppLocalizations.of(context).retry),
                      ),
                    ],
                  ),
                  data: (phone) => phone == null
                      ? Text(
                          ur ? 'پہلے پروفائل میں ایمرجنسی رابطہ شامل کریں۔' : 'Add an emergency contact in your profile first.',
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              ur
                                  ? 'ایمرجنسی رابطہ: ${isolated(phone)}'
                                  : 'Emergency contact: $phone',
                            ),
                            const SizedBox(height: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: HaqPalette.urgentRed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _sendFamilyAlert(phone),
                              child: Text(
                                ur ? 'SMS کھولیں' : 'Open Pre-Filled SMS',
                              ),
                            ),
                          ],
                        ),
                ),
              if (_smsError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _smsError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_off_outlined, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ur
                          ? 'لوکیشن لنک شامل نہیں۔'
                          : 'Location link not included.',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ur ? 'قانونی امداد کی ہیلپ لائنز' : 'Legal aid helplines',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _call('1099'),
                child: Text(
                  ur
                      ? 'وزارت انسانی حقوق، مفت قانونی مشورہ: 1099'
                      : 'Ministry of Human Rights, free legal advice: 1099',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ur ? 'رات کو بند ہوتی ہے' : 'Not open at night',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _call('15'),
                child: Text(ur ? 'پولیس ایمرجنسی: 15' : 'Police emergency: 15'),
              ),
              if (_callError case final error?) ...[
                const SizedBox(height: 8),
                HaqActionNotice(message: error),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          ur
              ? 'اگر خطرہ ہو تو پہلے مدد بلائیں۔'
              : 'If you are in danger, call for help first.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: DiscoveryStyle.green(context),
          ),
        ),
        const SizedBox(height: 12),
        const NotGovernmentNotice(),
      ],
    );
  }
}

/// A list in the app's language, read in that language's direction.
class _Bullets extends StatelessWidget {
  const _Bullets(this.items);
  final List<String> items;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final item in items) Text('• $item')],
    ),
  );
}
