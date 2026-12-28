import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../data/supabase_notices_repository.dart';
import '../domain/notice.dart';
import 'notices_button.dart';

/// What the server told this person, the newest first. It names no person and
/// no case; the screen that a notice opens shows the rest.
class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key, required this.lawyer});
  final bool lawyer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(
      lawyer ? lawyerOwnerProvider : citizenOwnerProvider,
    );
    if (owner == null) return const SizedBox.shrink();
    return _NoticeList(key: ValueKey(owner), owner: owner, lawyer: lawyer);
  }
}

class _NoticeList extends ConsumerStatefulWidget {
  const _NoticeList({super.key, required this.owner, required this.lawyer});
  final String owner;
  final bool lawyer;

  @override
  ConsumerState<_NoticeList> createState() => _NoticeListState();
}

class _NoticeListState extends ConsumerState<_NoticeList> {
  /// Those that were new when they were shown first. They keep their mark
  /// while the list is open.
  final _new = <String>{};

  @override
  void initState() {
    super.initState();
    // The bell may have read them a while ago.
    final notices = noticesProvider(widget.owner);
    if (ref.read(notices.exists)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(notices);
      });
    }
  }

  Future<void> _markRead(List<Notice> notices) async {
    final ids = [
      for (final notice in notices)
        if (notice.isNew && _new.add(notice.id)) notice.id,
    ];
    if (ids.isEmpty) return;
    // The bell needs its new number also when this list was closed meanwhile.
    final scope = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(noticesRepositoryProvider).markRead(widget.owner, ids);
    } catch (_) {
      // They stay new, and the next look at the list tries again.
      return;
    }
    scope.invalidate(noticesProvider(widget.owner));
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    String t(String en, String urdu) => ur ? urdu : en;
    final notices = noticesProvider(widget.owner);
    final state = ref.watch(notices);
    ref.listen(notices, (_, loaded) {
      if (loaded case AsyncData(:final value, isLoading: false)) {
        _markRead(value);
      }
    });
    final title = t('Notices', 'اطلاعات');
    return EntryPage(
      title: title,
      compactHeader: true,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      onRefresh: () async {
        ref.invalidate(notices);
        try {
          await ref.read(notices.future);
        } catch (_) {
          // Said on the page.
        }
      },
      bottomNavigationBar: widget.lawyer
          ? LawyerNavigation(selectedIndex: 0, ur: ur)
          : const CitizenDiscoveryNavigation(selectedIndex: 3),
      children: [
        if (state.isLoading && !state.hasValue) const LinearProgressIndicator(),
        if (state.hasError && !state.isLoading) ...[
          Text(
            t(
              'The notices could not be loaded. Check your connection and try again.',
              'اطلاعات لوڈ نہیں ہو سکیں۔ کنکشن چیک کریں اور دوبارہ کوشش کریں۔',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(notices),
            child: Text(AppLocalizations.of(context).retry),
          ),
          const SizedBox(height: 12),
        ],
        if (state.value case final list?)
          if (list.isEmpty)
            HaqEmptyState(
              icon: Icons.notifications_none,
              title: t('No notices yet', 'ابھی کوئی اطلاع نہیں'),
              body: t(
                'When something changes on your requests or cases, you see it here.',
                'جب آپ کی درخواستوں یا مقدمات میں کچھ بدلے گا تو وہ یہاں دکھائی دے گا۔',
              ),
            )
          else
            for (final notice in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LinkCard(
                  icon: _icon(notice.kind),
                  title: _text(
                    notice.kind,
                    t,
                    gone: widget.lawyer
                        ? AppLocalizations.of(context).noticePersonGone
                        : AppLocalizations.of(context).noticeLawyerGone,
                  ),
                  subtitle: _date(notice.at, ur),
                  badge: notice.isNew || _new.contains(notice.id)
                      ? DiscoveryStyle.badge(context, t('New', 'نئی'))
                      : null,
                  onTap: () => context.go(_target(notice.kind)),
                ),
              ),
      ],
    );
  }

  String _target(NoticeKind? kind) => switch (kind) {
    NoticeKind.applicationDecided =>
      widget.lawyer ? lawyerProfilePath : lawyerApplicationStatusPath,
    _ => widget.lawyer ? lawyerRequestsPath : citizenHistoryPath,
  };
}

String _date(DateTime at, bool ur) {
  final date = DateFormat('d MMM yyyy, h:mm a').format(at.toLocal());
  return ur ? isolated(date) : date;
}

IconData _icon(NoticeKind? kind) => switch (kind) {
  NoticeKind.applicationDecided => Icons.badge_outlined,
  NoticeKind.requestReceived ||
  NoticeKind.requestAnswered ||
  NoticeKind.requestCancelled => Icons.inbox_outlined,
  NoticeKind.caseShared ||
  NoticeKind.sharingStopped ||
  NoticeKind.stageChanged ||
  NoticeKind.updateShared => Icons.work_outline,
  NoticeKind.contactUnavailable => Icons.person_off_outlined,
  null => Icons.notifications_none,
};

/// [gone] is the text for a person who is not there any more. It depends on
/// who reads it.
String _text(
  NoticeKind? kind,
  String Function(String en, String urdu) t, {
  required String gone,
}) => switch (kind) {
  NoticeKind.contactUnavailable => gone,
  NoticeKind.applicationDecided => t(
    'Your lawyer application was reviewed.',
    'آپ کی وکیل کی درخواست کا جائزہ مکمل ہو گیا ہے۔',
  ),
  NoticeKind.requestReceived => t(
    'You have a new request.',
    'آپ کو ایک نئی درخواست ملی ہے۔',
  ),
  NoticeKind.requestAnswered => t(
    'A lawyer answered your request.',
    'ایک وکیل نے آپ کی درخواست کا جواب دیا ہے۔',
  ),
  NoticeKind.requestCancelled => t(
    'One of your requests was cancelled.',
    'آپ کی ایک درخواست منسوخ ہو گئی ہے۔',
  ),
  NoticeKind.caseShared => t(
    'A lawyer shared a case with you.',
    'ایک وکیل نے آپ کے ساتھ مقدمہ شیئر کیا ہے۔',
  ),
  NoticeKind.sharingStopped => t(
    'A lawyer stopped sharing a case with you.',
    'ایک وکیل نے آپ کے ساتھ مقدمہ شیئر کرنا روک دیا ہے۔',
  ),
  NoticeKind.stageChanged => t(
    'A shared case moved to a new stage.',
    'شیئر کیا گیا ایک مقدمہ نئے مرحلے میں چلا گیا ہے۔',
  ),
  NoticeKind.updateShared => t(
    'A shared case has a new update.',
    'شیئر کیے گئے ایک مقدمے میں نئی اپڈیٹ ہے۔',
  ),
  null => t(
    'Something changed on your account.',
    'آپ کے اکاؤنٹ میں کچھ بدلا ہے۔',
  ),
};
