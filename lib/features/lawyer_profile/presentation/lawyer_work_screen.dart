import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_page.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/lawyer_work_repository.dart';

final lawyerWorkProvider = FutureProvider.autoDispose
    .family<List<LawyerWorkItem>, ({String owner, bool cases})>((ref, args) {
  final owner = lawyerProfileOwner(
    ref.watch(accountResolutionProvider),
    ref.watch(authenticationControllerProvider),
  );
  if (owner != args.owner) throw StateError('Account unavailable');
  return ref.watch(lawyerWorkRepositoryProvider).load(owner!, cases: args.cases);
}, retry: (_, _) => null);

class LawyerWorkScreen extends ConsumerWidget {
  const LawyerWorkScreen({super.key, required this.cases});
  final bool cases;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = lawyerProfileOwner(
      ref.watch(accountResolutionProvider),
      ref.watch(authenticationControllerProvider),
    );
    if (owner == null) return const SizedBox.shrink();
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    String t(String en, String urdu) => ur ? urdu : en;
    final provider = lawyerWorkProvider((owner: owner, cases: cases));
    final state = ref.watch(provider);
    return EntryPage(
      title: cases ? t('Cases', 'مقدمات') : t('Requests', 'درخواستیں'),
      compactHeader: true,
      children: [
        if (state.isLoading) const LinearProgressIndicator(),
        if (state.hasError) ...[
          Text(t('Unable to load. Please try again.', 'فہرست لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔')),
          OutlinedButton(onPressed: () => ref.invalidate(provider), child: Text(t('Retry', 'دوبارہ کوشش کریں'))),
        ],
        if (state.value != null && !state.isLoading && !state.hasError) ...[
          if (state.value!.isEmpty) Text(t('No items yet.', 'ابھی کوئی اندراج نہیں۔')),
          for (final item in state.value!)
            _WorkCard(key: ValueKey((owner, item.id)), owner: owner, item: item, cases: cases),
        ],
        TextButton(onPressed: () => context.go(lawyerProfilePath), child: Text(t('My Profile', 'میرا پروفائل'))),
        TextButton(
          onPressed: () => ref.read(authenticationControllerProvider.notifier).signOut(),
          child: Text(t('Sign out', 'سائن آؤٹ')),
        ),
      ],
    );
  }
}

class _WorkCard extends ConsumerStatefulWidget {
  const _WorkCard({super.key, required this.owner, required this.item, required this.cases});
  final String owner;
  final LawyerWorkItem item;
  final bool cases;
  @override
  ConsumerState<_WorkCard> createState() => _WorkCardState();
}

class _WorkCardState extends ConsumerState<_WorkCard> {
  bool busy = false;
  bool uncertain = false;
  @override
  Widget build(BuildContext context) {
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    String t(String en, String urdu) => ur ? urdu : en;
    Future<void> decide(bool accept) async {
      if (busy || uncertain) return;
      setState(() => busy = true);
      try {
        await ref.read(lawyerWorkRepositoryProvider).decide(widget.owner, widget.item.id, accept);
        if (!mounted) return;
        ref.invalidate(lawyerWorkProvider((owner: widget.owner, cases: false)));
      } catch (_) {
        if (mounted) setState(() { busy = false; uncertain = true; });
      }
    }
    return EntryCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.item.title),
        Text(widget.item.status),
        if (busy) const LinearProgressIndicator(),
        if (uncertain) ...[
          Text(t('The result could not be confirmed. Reload before trying again.', 'نتیجے کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے فہرست لوڈ کریں۔')),
          TextButton(
            onPressed: () => ref.invalidate(lawyerWorkProvider((owner: widget.owner, cases: widget.cases))),
            child: Text(t('Reload', 'دوبارہ لوڈ کریں')),
          ),
        ],
        if (!widget.cases && widget.item.status == 'sent' && !uncertain)
          Wrap(spacing: 8, children: [
            FilledButton(onPressed: busy ? null : () => decide(true), child: Text(t('Accept', 'قبول کریں'))),
            OutlinedButton(onPressed: busy ? null : () => decide(false), child: Text(t('Decline', 'انکار کریں'))),
          ]),
        if (widget.cases && widget.item.hasShare)
          Text(t('Shared-case changes are unavailable until withdrawal is supported.', 'شیئر شدہ مقدمے میں تبدیلی فی الحال دستیاب نہیں۔')),
      ],
    ));
  }
}
