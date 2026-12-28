import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../phone_sharing/data/supabase_phone_sharing_repository.dart';
import '../../phone_sharing/presentation/end_request.dart';
import '../domain/contact_state.dart';

/// Says on a card that the other person cannot be reached here now. The app
/// does not know why, and does not say that it could be a suspension.
class ContactGoneText extends StatelessWidget {
  const ContactGoneText(this.contact, {super.key, required this.withLawyer});
  final ContactState contact;

  /// Whether the other person is the lawyer. Otherwise it is the citizen.
  final bool withLawyer;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        !withLawyer
            ? text.personGone
            : contact == ContactState.goneCanEnd
            ? '${text.lawyerGone} ${text.lawyerGoneEnd}'
            : text.lawyerGone,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The same on an accepted request, in place of the phone numbers, with the
/// button that ends it.
class GoneRequest extends ConsumerStatefulWidget {
  const GoneRequest({
    super.key,
    required this.userId,
    required this.requestId,
    required this.contact,
    required this.withLawyer,
    required this.onEnded,
  });
  final String userId;
  final String requestId;
  final ContactState contact;
  final bool withLawyer;

  /// Reads the list again after the request has ended.
  final VoidCallback onEnded;

  @override
  ConsumerState<GoneRequest> createState() => _GoneRequestState();
}

class _GoneRequestState extends ConsumerState<GoneRequest> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _end() async {
    final text = AppLocalizations.of(context);
    final confirmed = await confirmEndRequest(
      context,
      what: widget.withLawyer
          ? '${text.goneEndWhat} ${text.goneEndKeeps}'
          : text.goneEndWhat,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(phoneSharingRepositoryProvider)
          .end(widget.userId, widget.requestId);
    } catch (_) {
      _failed = true;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!_failed) widget.onEnded();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ContactGoneText(widget.contact, withLawyer: widget.withLawyer),
      if (_busy) const LinearProgressIndicator(),
      if (_failed) Text(AppLocalizations.of(context).goneEndFailed),
      if (widget.contact == ContactState.goneCanEnd) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _busy ? null : _end,
          child: Text(
            endRequestLabel(
              Localizations.localeOf(context).languageCode == 'ur',
            ),
          ),
        ),
      ],
    ],
  );
}
