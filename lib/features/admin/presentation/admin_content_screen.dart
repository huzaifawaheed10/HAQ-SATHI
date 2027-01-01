import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../emergency/data/helpline_repository.dart';
import '../../emergency/domain/helpline.dart';
import '../../emergency/presentation/helplines_provider.dart';
import '../../rights/data/article_review_repository.dart';
import '../../rights/data/bundled_rights_content_repository.dart';
import '../../rights/domain/article_review.dart';
import '../../rights/domain/rights_article.dart';
import '../../rights/presentation/article_reviews_provider.dart';
import '../data/supabase_admin_content_repository.dart';
import '../domain/admin_content.dart';
import 'admin_page.dart';

/// An article of the app and what is recorded about its review.
typedef ArticleAudit = ({RightsArticle article, ArticleReview? review});

final articleAuditProvider = FutureProvider.autoDispose<List<ArticleAudit>>((
  ref,
) async {
  final (articles, reviews) = await (
    ref.watch(rightsContentRepositoryProvider).articles(),
    ref.watch(articleReviewRepositoryProvider).load(),
  ).wait;
  final byArticle = {for (final review in reviews) review.articleNo: review};
  return [
    for (final article in articles)
      (article: article, review: byArticle[article.no]),
  ];
}, retry: (_, _) => null);

/// Only what the server has, because only that can be changed.
final _helplinesProvider = FutureProvider.autoDispose<List<Helpline>>(
  (ref) => ref.watch(helplineRepositoryProvider).load(),
  retry: (_, _) => null,
);

/// What shows the helplines or the reviews, also on a page below this one.
final _helplineLists = <ProviderOrFamily>[
  _helplinesProvider,
  helplinesProvider,
];
final _reviewLists = <ProviderOrFamily>[
  articleAuditProvider,
  articleReviewsProvider,
];

/// The Content tab: the helplines, and who reviewed which article.
class AdminContentScreen extends ConsumerWidget {
  const AdminContentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final titles = Theme.of(context).textTheme.titleMedium;
    final ur = isUrduContext(context);
    final helplines = ref.watch(_helplinesProvider);
    final articles = ref.watch(articleAuditProvider);
    Widget failed(ProviderOrFamily provider) => HaqActionNotice(
      message: text.adminContentFailed,
      actionLabel: text.retry,
      onAction: () => ref.invalidate(provider),
    );
    return AdminPage(
      tab: AdminTab.content,
      children: [
        Text(text.adminHelplines, style: titles),
        ...helplines.when(
          skipLoadingOnRefresh: !helplines.hasError,
          loading: () => const [LinearProgressIndicator()],
          error: (_, _) => [failed(_helplinesProvider)],
          data: (lines) => [
            if (lines.isNotEmpty)
              HaqRows([
                for (final line in lines)
                  HaqLinkRow(
                    icon: HaqIcons.phone,
                    label: line.name(ur: ur),
                    detail: isolated(line.phone),
                    onTap: () => _editHelpline(context, line),
                  ),
              ]),
            OutlinedButton.icon(
              onPressed: () => _editHelpline(context, null),
              icon: const Icon(HaqIcons.plus, size: 18),
              label: Text(text.adminHelplineAdd),
            ),
          ],
        ),
        const HaqLine(),
        Text(text.adminArticles, style: titles),
        HaqNote(text.adminArticlesNote),
        ...articles.when(
          skipLoadingOnRefresh: !articles.hasError,
          loading: () => const [LinearProgressIndicator()],
          error: (_, _) => [failed(articleAuditProvider)],
          data: (articles) => [
            HaqRows([
              for (final audit in articles) _ArticleRow(audit: audit, ur: ur),
            ]),
          ],
        ),
      ],
    );
  }

  void _editHelpline(BuildContext context, Helpline? line) => showDialog<void>(
    context: context,
    builder: (_) => _HelplineDialog(line: line),
  );
}

class _ArticleRow extends StatelessWidget {
  const _ArticleRow({required this.audit, required this.ur});
  final ArticleAudit audit;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final (:article, :review) = audit;
    final current =
        review != null && review.textHash == articleTextHash(article);
    return HaqLinkRow(
      label: text.adminArticle(article.no, isolated(article.title)),
      detail: review == null
          ? null
          : current
          ? '${isolated(review.reviewer)}$midDot${_date(review.reviewedOn)}'
          : text.adminReviewOld,
      end: HaqChip(
        current ? text.adminReviewed : text.adminNotReviewed,
        tone: current ? HaqTone.mint : HaqTone.gold,
      ),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _ReviewDialog(audit: audit),
      ),
    );
  }
}

String _date(DateTime day) => isolated(DateFormat('d MMM yyyy').format(day));

/// What the two dialogs share: sending a change, and saying how it went.
mixin _Sends<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  ContentProblem? problem;

  /// Sends the change, then reads [lists] again and closes the dialog.
  Future<void> send(
    Future<void> Function(AdminContentRepository content, String admin) change,
    List<ProviderOrFamily> lists,
  ) async {
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final admin = ref.read(signedInUserProvider);
    if (busy || admin == null) return;
    setState(() {
      busy = true;
      problem = null;
    });
    ContentProblem? failed;
    try {
      await change(ref.read(adminContentRepositoryProvider), admin);
    } on ContentFailure catch (error) {
      failed = error.problem;
    } catch (_) {
      failed = ContentProblem.notDone;
    }
    if (!mounted) return;
    // Without an answer the change may be there too.
    lists.forEach(ref.invalidate);
    if (failed != null) {
      return setState(() {
        busy = false;
        problem = failed;
      });
    }
    messenger.showSnackBar(SnackBar(content: Text(text.adminContentSaved)));
    Navigator.pop(context);
  }

  List<Widget> result(AppLocalizations text) => [
    if (busy) const LinearProgressIndicator(),
    if (problem case final problem?)
      HaqActionNotice(
        message: switch (problem) {
          ContentProblem.invalid => text.adminContentInvalid,
          ContentProblem.notDone => text.adminContentNotDone,
        },
      ),
  ];
}

class _HelplineDialog extends ConsumerStatefulWidget {
  const _HelplineDialog({required this.line});

  /// Null for a new one.
  final Helpline? line;

  @override
  ConsumerState<_HelplineDialog> createState() => _HelplineDialogState();
}

class _HelplineDialogState extends ConsumerState<_HelplineDialog>
    with _Sends<_HelplineDialog> {
  final _form = GlobalKey<FormState>();
  late final _nameEn = TextEditingController(text: widget.line?.nameEn);
  late final _nameUr = TextEditingController(text: widget.line?.nameUr);
  late final _phone = TextEditingController(text: widget.line?.phone);
  late final _area = TextEditingController(
    text: widget.line?.area ?? 'Pakistan',
  );
  late final _source = TextEditingController(text: widget.line?.source);
  late final _noteEn = TextEditingController(text: widget.line?.noteEn);
  late final _noteUr = TextEditingController(text: widget.line?.noteUr);

  @override
  void dispose() {
    for (final field in [
      _nameEn,
      _nameUr,
      _phone,
      _area,
      _source,
      _noteEn,
      _noteUr,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  String? _written(TextEditingController field) =>
      field.text.trim().isEmpty ? null : field.text.trim();

  Helpline get _typed => Helpline(
    id: widget.line?.id ?? '',
    nameEn: _nameEn.text.trim(),
    nameUr: _nameUr.text.trim(),
    phone: _phone.text.trim(),
    area: _area.text.trim(),
    source: _source.text.trim(),
    noteEn: _written(_noteEn),
    noteUr: _written(_noteUr),
  );

  bool get _changed {
    final line = widget.line;
    return line == null
        ? [
            _nameEn,
            _nameUr,
            _phone,
            _source,
            _noteEn,
            _noteUr,
          ].any((field) => _written(field) != null)
        : _typed != line;
  }

  Future<void> _save() async {
    if (!checkForm(_form)) return;
    await send(
      (content, admin) =>
          content.saveHelpline(admin, _typed, isNew: widget.line == null),
      _helplineLists,
    );
  }

  Future<void> _remove() async {
    final text = AppLocalizations.of(context);
    final line = widget.line!;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => HaqDialog(
        content: Text(
          text.adminHelplineRemoveAsk(
            isolated(line.name(ur: isUrduContext(context))),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(text.adminHelplineRemove),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await send(
      (content, admin) => content.removeHelpline(admin, line.id),
      _helplineLists,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    Widget field(
      String label,
      TextEditingController controller, {
      TextDirection? direction,
      TextInputType? keyboard,
      String? Function(String typed)? check,
      bool optional = false,
      int limit = 120,
    }) => LabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        readOnly: busy,
        maxLength: limit,
        textDirection: direction,
        minLines: 1,
        maxLines: longestTyped,
        keyboardType: keyboard ?? TextInputType.text,
        inputFormatters: [noLineBreak],
        enableIMEPersonalizedLearning: false,
        decoration: const InputDecoration(counterText: '', errorMaxLines: 3),
        validator: (value) {
          final typed = (value ?? '').trim();
          if (typed.isEmpty && !optional) return text.adminFieldNeeded;
          return check?.call(typed);
        },
      ),
    );
    String? both(String _) =>
        (_written(_noteEn) == null) == (_written(_noteUr) == null)
        ? null
        : text.adminHelplineNotes;
    return UnsavedEntries(
      hasEntries: () => _changed,
      busy: busy,
      child: HaqDialog(
        title: Text(
          widget.line == null ? text.adminHelplineAdd : text.adminHelplineEdit,
        ),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              field(
                text.adminHelplineNameEn,
                _nameEn,
                direction: TextDirection.ltr,
              ),
              field(
                text.adminHelplineNameUr,
                _nameUr,
                direction: TextDirection.rtl,
              ),
              field(
                text.adminHelplinePhone,
                _phone,
                direction: TextDirection.ltr,
                keyboard: TextInputType.phone,
                // The rule of the server.
                check: (typed) =>
                    RegExp(r'^\+?[0-9][0-9 -]{1,20}$').hasMatch(typed)
                    ? null
                    : text.adminPhoneWrong,
              ),
              field(text.adminHelplineArea, _area),
              field(
                text.adminHelplineSource,
                _source,
                direction: TextDirection.ltr,
                keyboard: TextInputType.url,
                limit: 400,
                check: (typed) => RegExp(r'^https://\S{4,}$').hasMatch(typed)
                    ? null
                    : text.adminSourceWrong,
              ),
              field(
                text.adminHelplineNoteEn,
                _noteEn,
                direction: TextDirection.ltr,
                optional: true,
                check: both,
              ),
              field(
                text.adminHelplineNoteUr,
                _noteUr,
                direction: TextDirection.rtl,
                optional: true,
                check: both,
              ),
              ...result(text),
            ],
          ),
        ),
        actions: [
          if (widget.line != null)
            OutlinedButton(
              style: haqKey(
                context,
                kind: KeyKind.quietDanger,
                size: KeySize.medium,
              ),
              onPressed: busy ? null : _remove,
              child: Text(text.adminHelplineRemove),
            ),
          OutlinedButton(
            onPressed: busy ? null : () => LeaveScope.back(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(text.adminContentSave),
          ),
        ],
      ),
    );
  }
}

/// Records who reviewed an article and when. Shows both summaries, so that it
/// is clear what was reviewed.
class _ReviewDialog extends ConsumerStatefulWidget {
  const _ReviewDialog({required this.audit});
  final ArticleAudit audit;

  @override
  ConsumerState<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends ConsumerState<_ReviewDialog>
    with _Sends<_ReviewDialog> {
  late final _name = TextEditingController(text: widget.audit.review?.reviewer);
  late DateTime _day = widget.audit.review?.reviewedOn ?? DateTime.now();
  bool _sure = false;
  bool _checked = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _named => _name.text.trim().length >= 3;

  Future<void> _save() async {
    setState(() => _checked = true);
    if (!_named || !_sure) return;
    final article = widget.audit.article;
    await send(
      (content, admin) => content.saveReview(
        admin,
        ArticleReview(
          articleNo: article.no,
          reviewer: _name.text.trim(),
          reviewedOn: _day,
          textHash: articleTextHash(article),
        ),
      ),
      _reviewLists,
    );
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: now,
      builder: AppTheme.picker,
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final (:article, :review) = widget.audit;
    return UnsavedEntries(
      hasEntries: () => _name.text.trim() != (review?.reviewer ?? ''),
      busy: busy,
      child: HaqDialog(
        title: Text(text.adminArticle(article.no, isolated(article.title))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              article.simpleEn,
              textDirection: TextDirection.ltr,
              style: AppTheme.linesOf(urdu: false),
            ),
            Text(
              article.simpleUr,
              textDirection: TextDirection.rtl,
              style: AppTheme.linesOf(urdu: true),
            ),
            LabeledField(
              label: text.adminReviewerName,
              child: TextField(
                controller: _name,
                readOnly: busy,
                maxLength: 120,
                minLines: 1,
                maxLines: longestTyped,
                keyboardType: TextInputType.text,
                inputFormatters: [noLineBreak],
                enableIMEPersonalizedLearning: false,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  counterText: '',
                  errorText: _checked && !_named ? text.adminFieldNeeded : null,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : _pickDay,
              icon: const Icon(HaqIcons.calendar, size: 18),
              label: Text('${text.adminReviewedOn}: ${_date(_day)}'),
            ),
            HaqCheckRow(
              label: text.adminReviewSure,
              value: _sure,
              onChanged: busy ? null : (value) => setState(() => _sure = value),
            ),
            if (_checked && !_sure)
              Text(
                text.adminReviewConfirmNeeded,
                style: TextStyle(color: HaqPalette.of(context).redText),
              ),
            ...result(text),
          ],
        ),
        actions: [
          if (review != null)
            OutlinedButton(
              style: haqKey(
                context,
                kind: KeyKind.quietDanger,
                size: KeySize.medium,
              ),
              onPressed: busy
                  ? null
                  : () => send(
                      (content, admin) =>
                          content.removeReview(admin, article.no),
                      _reviewLists,
                    ),
              child: Text(text.adminReviewRemove),
            ),
          OutlinedButton(
            onPressed: busy ? null : () => LeaveScope.back(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(text.adminContentSave),
          ),
        ],
      ),
    );
  }
}
