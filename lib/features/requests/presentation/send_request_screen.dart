import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../discovery/presentation/lawyer_widgets.dart';
import '../../discovery/presentation/portfolio_screen.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../rights/domain/legal_content.dart';
import '../../rights/presentation/rights_providers.dart';
import '../domain/consultation.dart';
import 'consultation_widgets.dart';
import 'request_providers.dart';

class SendRequestScreen extends ConsumerStatefulWidget {
  const SendRequestScreen(this.lawyerId, {super.key});

  final String lawyerId;

  @override
  ConsumerState<SendRequestScreen> createState() => _SendRequestScreenState();
}

class _SendRequestScreenState extends ConsumerState<SendRequestScreen> {
  final _description = TextEditingController();
  ConsultationPurpose _purpose = ConsultationPurpose.consultation;
  late final Set<String> _available;
  late final Set<String> _articles;
  bool _sharePhone = false;
  bool _sent = false;
  ({String fingerprint, String key})? _attempt;

  @override
  void initState() {
    super.initState();
    final search = ref.read(rightsSearchProvider);
    _available = {
      for (final article in search?.results ?? const <Article>[])
        article.number,
    };
    _articles = {..._available};
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  /// One key per distinct request: unchanged retries reuse it, edits do not.
  String _keyFor(String fingerprint) {
    if (_attempt?.fingerprint != fingerprint) {
      _attempt = (fingerprint: fingerprint, key: randomUuid());
    }
    return _attempt!.key;
  }

  Future<void> _send() async {
    final text = _description.text.trim();
    if (text.isEmpty) return showMessage(context, context.l10n.describeFirst);
    final articles = _articles.toList()..sort();
    await ref
        .read(consultationRepositoryProvider)
        .submit(
          NewConsultation(
            lawyerId: widget.lawyerId,
            purpose: _purpose,
            description: text,
            sharePhone: _sharePhone,
            articleNumbers: articles,
            idempotencyKey: _keyFor('$_purpose|$text|$_sharePhone|$articles'),
          ),
        );
    ref.invalidate(consultationsProvider);
    if (mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phone = ref.watch(myContactsProvider).value?.phone;
    return LawyerPage(
      lawyerId: widget.lawyerId,
      title: _sent ? l.requestSent : l.sendRequest,
      citizenOnly: true,
      builder: (context, lawyer, _) => _sent
          ? [
              MessageState(
                icon: LucideIcons.check,
                title: l.requestSent,
                message: l.requestSentBody(lawyer.name),
              ),
              ActionButton(
                l.viewHistory,
                onPressed: () async => context.go('/history'),
              ),
              ActionButton(
                l.backToLawyers,
                tone: ActionTone.outline,
                onPressed: () async => context.go('/lawyers'),
              ),
            ]
          : [
              HaqCard(child: LawyerHeader(lawyer)),
              FieldLabel(l.purpose),
              ChoiceChips(
                options: {
                  for (final purpose in ConsultationPurpose.values)
                    purpose: purposeLabel(context, purpose),
                },
                selected: {_purpose},
                onSelected: (value) => setState(() => _purpose = value),
              ),
              LabeledField(
                label: l.describeQuestion,
                controller: _description,
                maxLines: 8,
                maxLength: 2000,
              ),
              if (_available.isNotEmpty) ...[
                FieldLabel(l.matchedRights),
                ChoiceChips(
                  options: {
                    for (final number in _available)
                      number: l.articleShort(number),
                  },
                  selected: _articles,
                  onSelected: (value) => setState(
                    () => _articles.contains(value)
                        ? _articles.remove(value)
                        : _articles.add(value),
                  ),
                ),
              ],
              SwitchRow(
                label: l.sharePhoneIfAccepted,
                subtitle: phone ?? l.addPhoneFirst,
                value: _sharePhone,
                onChanged: phone == null
                    ? null
                    : (value) => setState(() => _sharePhone = value),
              ),
              if (phone == null)
                TextButton(
                  onPressed: () => context.push('/profile'),
                  child: Text(l.addPhone),
                ),
              InfoNote(l.requestNote),
              ActionButton(
                l.sendRequest,
                onPressed: lawyer.available ? _send : null,
              ),
              HaqCard.column(
                title: l.whatNext,
                children: [
                  BulletList([l.requestNext1, l.requestNext2, l.requestNext3]),
                ],
              ),
              InfoNote(l.notAdvice),
            ],
    );
  }
}

String randomUuid() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = bytes[6] & 0x0f | 0x40;
  bytes[8] = bytes[8] & 0x3f | 0x80;
  final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')]
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
