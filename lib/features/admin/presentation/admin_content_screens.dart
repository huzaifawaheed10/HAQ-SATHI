import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../rights/domain/legal_content.dart';
import '../../rights/presentation/rights_providers.dart';
import '../domain/admin.dart';
import 'admin_providers.dart';

Widget _statusPill(BuildContext context, ContentStatus status) =>
    switch (status) {
      ContentStatus.draft ||
      ContentStatus.reviewed => Pill(context.l10n.draft, tone: PillTone.gold),
      ContentStatus.published => Pill(context.l10n.published),
      ContentStatus.withdrawn => Pill(
        context.l10n.withdrawn,
        tone: PillTone.outline,
      ),
    };

class AdminContentScreen extends ConsumerWidget {
  const AdminContentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.contentReview,
      onRefresh: () async {
        ref.invalidate(adminArticlesProvider);
        ref.invalidate(adminGuidesProvider);
        ref.invalidate(adminHelplinesProvider);
      },
      children: [
        InfoNote(l.contentGateNote),
        HaqCard.column(
          title: l.arrestGuide,
          children: [
            AsyncView(
              value: ref.watch(adminGuidesProvider),
              onRetry: () => ref.invalidate(adminGuidesProvider),
              builder: (versions) => Column(
                spacing: 8,
                children: [
                  for (final guide in versions.take(3))
                    Row(
                      children: [
                        Expanded(child: Text(l.versionNo(guide.version))),
                        _statusPill(context, guide.status),
                      ],
                    ),
                  ActionButton(
                    versions.isEmpty ? l.writeGuide : l.openGuide,
                    tone: ActionTone.soft,
                    onPressed: () async => context.push('/admin/guide'),
                  ),
                ],
              ),
            ),
          ],
        ),
        HaqCard.column(
          title: l.helplines,
          children: [
            AsyncView(
              value: ref.watch(adminHelplinesProvider),
              onRetry: () => ref.invalidate(adminHelplinesProvider),
              builder: (lines) => Column(
                spacing: 4,
                children: [
                  for (final line in lines)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${line.nameEn} · ${line.phone}'),
                      subtitle: Text(line.jurisdiction),
                      trailing: line.active && line.verified
                          ? Pill(l.published)
                          : Pill(l.hidden, tone: PillTone.gold),
                      onTap: () => context.push('/admin/helpline', extra: line),
                    ),
                  ActionButton(
                    l.addHelpline,
                    tone: ActionTone.soft,
                    onPressed: () async => context.push('/admin/helpline'),
                  ),
                ],
              ),
            ),
          ],
        ),
        HaqCard.column(
          title: l.constitutionArticles,
          children: [
            AsyncView(
              value: ref.watch(adminArticlesProvider),
              onRetry: () => ref.invalidate(adminArticlesProvider),
              builder: (versions) {
                final latest = <String, ArticleVersion>{};
                for (final item in versions) {
                  latest.putIfAbsent(item.article.number, () => item);
                }
                if (latest.isEmpty) return Text(l.importNeeded);
                return Column(
                  children: [
                    for (final item in latest.values)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${item.article.number} · ${item.article.titleEn}',
                        ),
                        subtitle: Text(l.versionNo(item.article.version)),
                        trailing: _statusPill(context, item.status),
                        onTap: () => context.push(
                          '/admin/articles/${item.article.number}',
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Asks who reviewed the content and when, then publishes.
class PublishCard extends StatefulWidget {
  const PublishCard({required this.onPublish, super.key});

  final Future<void> Function(String reviewer, DateTime day) onPublish;

  @override
  State<PublishCard> createState() => _PublishCardState();
}

class _PublishCardState extends State<PublishCard> {
  final _reviewer = TextEditingController();
  DateTime? _day;

  @override
  void dispose() {
    _reviewer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HaqCard.column(
      title: l.publish,
      children: [
        Text(l.publishBody, style: context.text.bodySmall),
        LabeledField(
          label: l.reviewerName,
          controller: _reviewer,
          maxLength: 160,
        ),
        OutlinedButton.icon(
          icon: const Icon(LucideIcons.calendarDays),
          label: Text(_day == null ? l.reviewDate : context.date(_day!)),
          onPressed: () async {
            final now = DateTime.now();
            final day = await showDatePicker(
              context: context,
              firstDate: DateTime(now.year - 2),
              lastDate: now,
            );
            if (day != null && mounted) setState(() => _day = day);
          },
        ),
        ActionButton(
          l.publish,
          onPressed: () async {
            final reviewer = _reviewer.text.trim();
            if (reviewer.isEmpty || _day == null) {
              return showMessage(context, l.reviewerNeeded);
            }
            final confirmed = await confirmDialog(
              context,
              title: l.publish,
              message: l.publishConfirm(reviewer),
              confirmLabel: l.publish,
            );
            if (!confirmed) return;
            await widget.onPublish(reviewer, _day!);
            if (context.mounted) showMessage(context, l.done);
          },
        ),
      ],
    );
  }
}

class AdminArticleScreen extends ConsumerWidget {
  const AdminArticleScreen(this.number, {super.key});

  final String number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.articleTitle(number),
      children: [
        AsyncView(
          value: ref.watch(adminArticlesProvider),
          onRetry: () => ref.invalidate(adminArticlesProvider),
          builder: (versions) {
            final mine = [
              for (final item in versions)
                if (item.article.number == number) item,
            ];
            return mine.isEmpty
                ? MessageState(
                    icon: LucideIcons.bookOpenText,
                    title: l.articleMissing,
                  )
                : _ArticleEditor(
                    mine,
                    key: ValueKey(mine.first.article.version),
                  );
          },
        ),
      ],
    );
  }
}

class _ArticleEditor extends ConsumerStatefulWidget {
  const _ArticleEditor(this.versions, {super.key});

  final List<ArticleVersion> versions;

  @override
  ConsumerState<_ArticleEditor> createState() => _ArticleEditorState();
}

class _ArticleEditorState extends ConsumerState<_ArticleEditor> {
  Article get _article => widget.versions.first.article;
  late final _english = TextEditingController(text: _article.summaryEn);
  late final _urdu = TextEditingController(text: _article.summaryUr);
  late final _wordsEn = TextEditingController(
    text: _article.keywordsEn.join(', '),
  );
  late final _wordsUr = TextEditingController(
    text: _article.keywordsUr.join('، '),
  );

  @override
  void initState() {
    super.initState();
    for (final controller in [_english, _urdu, _wordsEn, _wordsUr]) {
      controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final controller in [_english, _urdu, _wordsEn, _wordsUr]) {
      controller.dispose();
    }
    super.dispose();
  }

  static List<String> _words(TextEditingController controller) => [
    for (final word in controller.text.split(RegExp('[,،\n]')))
      if (word.trim().isNotEmpty) word.trim(),
  ];

  /// Publishing acts on the stored version, so unsaved edits must block it.
  bool get _edited =>
      _english.text != _article.summaryEn ||
      _urdu.text != _article.summaryUr ||
      _wordsEn.text != _article.keywordsEn.join(', ') ||
      _wordsUr.text != _article.keywordsUr.join('، ');

  void _refresh() {
    ref.invalidate(adminArticlesProvider);
    ref.invalidate(legalContentProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = widget.versions.first.status;
    final published = widget.versions.any(
      (item) => item.status == ContentStatus.published,
    );
    return Column(
      spacing: 12,
      children: [
        HaqCard.column(
          title: _article.titleEn,
          children: [
            Row(
              children: [
                Expanded(child: Text(l.versionNo(_article.version))),
                _statusPill(context, status),
              ],
            ),
            Text(l.exactText, style: context.text.labelMedium),
            Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                width: double.infinity,
                child: SelectableText(
                  _article.officialText,
                  style: context.text.bodyMedium?.copyWith(
                    fontFamily: AppTheme.bodyFont,
                    height: 1.5,
                  ),
                ),
              ),
            ),
            Text(
              l.sourceLabelPage(
                _article.amendment,
                '${_article.sourcePage ?? '-'}',
              ),
              style: context.text.bodySmall,
            ),
          ],
        ),
        LabeledField(
          label: l.summaryEnglish,
          controller: _english,
          maxLines: 10,
          ltr: true,
        ),
        LabeledField(label: l.summaryUrdu, controller: _urdu, maxLines: 10),
        LabeledField(
          label: l.keywordsEnglish,
          controller: _wordsEn,
          maxLines: 4,
          ltr: true,
        ),
        LabeledField(label: l.keywordsUrdu, controller: _wordsUr, maxLines: 4),
        ActionButton(
          l.saveNewDraft,
          tone: ActionTone.outline,
          onPressed: !_edited
              ? null
              : () async {
                  await ref
                      .read(adminRepositoryProvider)
                      .reviseArticle(
                        _article,
                        summaryEn: _english.text.trim(),
                        summaryUr: _urdu.text.trim(),
                        keywordsEn: _words(_wordsEn),
                        keywordsUr: _words(_wordsUr),
                      );
                  _refresh();
                },
        ),
        if (_edited)
          InfoNote(l.saveBeforePublish, warning: true)
        else if (status == ContentStatus.draft)
          PublishCard(
            onPublish: (reviewer, day) async {
              await ref
                  .read(adminRepositoryProvider)
                  .publishArticle(_article, reviewer, day);
              _refresh();
            },
          ),
        if (published)
          ActionButton(
            l.withdrawArticle,
            tone: ActionTone.dangerSoft,
            onPressed: () async {
              final reason = await promptDialog(
                context,
                title: l.withdrawArticle,
                label: l.reason,
                confirmLabel: l.confirm,
                danger: true,
              );
              if (reason == null) return;
              await ref
                  .read(adminRepositoryProvider)
                  .withdrawArticle(_article.number, reason);
              _refresh();
            },
          ),
      ],
    );
  }
}

class AdminGuideScreen extends ConsumerWidget {
  const AdminGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HaqScaffold(
    title: context.l10n.arrestGuide,
    children: [
      AsyncView(
        value: ref.watch(adminGuidesProvider),
        onRetry: () => ref.invalidate(adminGuidesProvider),
        builder: (versions) => _GuideEditor(
          versions.firstOrNull,
          key: ValueKey(versions.firstOrNull?.version),
        ),
      ),
    ],
  );
}

class _GuideEditor extends ConsumerStatefulWidget {
  const _GuideEditor(this.latest, {super.key});

  final GuideVersion? latest;

  @override
  ConsumerState<_GuideEditor> createState() => _GuideEditorState();
}

class _GuideEditorState extends ConsumerState<_GuideEditor> {
  late final String _startEnglish = guideToText(
    widget.latest?.english ?? const [],
  );
  late final String _startUrdu = guideToText(widget.latest?.urdu ?? const []);
  late final _english = TextEditingController(text: _startEnglish)
    ..addListener(() => setState(() {}));
  late final _urdu = TextEditingController(text: _startUrdu)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _english.dispose();
    _urdu.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(adminGuidesProvider);
    ref.invalidate(legalContentProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final latest = widget.latest;
    final edited = _english.text != _startEnglish || _urdu.text != _startUrdu;
    return Column(
      spacing: 12,
      children: [
        if (latest != null)
          Row(
            children: [
              Expanded(child: Text(l.versionNo(latest.version))),
              _statusPill(context, latest.status),
            ],
          ),
        InfoNote(l.guideFormat),
        LabeledField(
          label: 'English',
          controller: _english,
          maxLines: 24,
          ltr: true,
        ),
        LabeledField(label: 'اردو', controller: _urdu, maxLines: 24),
        ActionButton(
          l.saveNewDraft,
          tone: ActionTone.outline,
          onPressed: !edited
              ? null
              : () async {
                  final english = guideFromText(_english.text);
                  final urdu = guideFromText(_urdu.text);
                  if (english == null || urdu == null) {
                    return showMessage(context, l.guideFormat);
                  }
                  await ref
                      .read(adminRepositoryProvider)
                      .saveGuide(english, urdu);
                  _refresh();
                },
        ),
        if (edited)
          InfoNote(l.saveBeforePublish, warning: true)
        else if (latest?.status == ContentStatus.draft)
          PublishCard(
            onPublish: (reviewer, day) async {
              await ref
                  .read(adminRepositoryProvider)
                  .publishGuide(latest!.version, reviewer, day);
              _refresh();
            },
          ),
      ],
    );
  }
}

class AdminHelplineScreen extends ConsumerStatefulWidget {
  const AdminHelplineScreen(this.helpline, {super.key});

  final HelplineRecord? helpline;

  @override
  ConsumerState<AdminHelplineScreen> createState() =>
      _AdminHelplineScreenState();
}

class _AdminHelplineScreenState extends ConsumerState<AdminHelplineScreen> {
  final _form = GlobalKey<FormState>();
  late final _nameEn = TextEditingController(text: widget.helpline?.nameEn);
  late final _nameUr = TextEditingController(text: widget.helpline?.nameUr);
  late final _phone = TextEditingController(text: widget.helpline?.phone);
  late final _area = TextEditingController(text: widget.helpline?.jurisdiction);
  late final _source = TextEditingController(text: widget.helpline?.sourceUrl);
  late bool _verified = widget.helpline?.verified ?? false;
  late bool _active = widget.helpline?.active ?? false;

  @override
  void dispose() {
    for (final controller in [_nameEn, _nameUr, _phone, _area, _source]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref
        .read(adminRepositoryProvider)
        .saveHelpline(
          HelplineRecord(
            id: widget.helpline?.id,
            nameEn: _nameEn.text.trim(),
            nameUr: _nameUr.text.trim(),
            phone: _phone.text.trim(),
            jurisdiction: _area.text.trim(),
            sourceUrl: _source.text.trim(),
            verified: _verified,
            active: _active && _verified,
          ),
        );
    ref.invalidate(adminHelplinesProvider);
    ref.invalidate(legalContentProvider);
    if (mounted) {
      showMessage(context, context.l10n.saved);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? required(String value) => value.isEmpty ? l.required : null;
    return HaqScaffold(
      title: l.helpline,
      bottom: ActionButton(l.save, onPressed: _save),
      children: [
        Form(
          key: _form,
          child: Column(
            spacing: 14,
            children: [
              LabeledField(
                label: l.nameEnglish,
                controller: _nameEn,
                validator: required,
              ),
              LabeledField(
                label: l.nameUrdu,
                controller: _nameUr,
                validator: required,
              ),
              LabeledField(
                label: l.phone,
                controller: _phone,
                ltr: true,
                maxLength: 40,
                keyboardType: TextInputType.phone,
                validator: (value) =>
                    RegExp(r'^\+?[0-9][0-9 \-]{1,38}$').hasMatch(value)
                    ? null
                    : l.invalidPhone,
              ),
              LabeledField(
                label: l.jurisdiction,
                controller: _area,
                validator: required,
              ),
              LabeledField(
                label: l.officialSource,
                controller: _source,
                hint: 'https://',
                ltr: true,
                keyboardType: TextInputType.url,
                validator: (value) =>
                    value.startsWith('https://') ? null : l.sourceNeeded,
              ),
              SwitchRow(
                label: l.numberVerified,
                subtitle: l.numberVerifiedBody,
                value: _verified,
                onChanged: (value) => setState(() => _verified = value),
              ),
              SwitchRow(
                label: l.showInApp,
                value: _active && _verified,
                onChanged: _verified
                    ? (value) => setState(() => _active = value)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
