import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../discovery/presentation/discovery_style.dart';
import '../data/phone_read_aloud.dart';
import '../domain/read_aloud.dart';
import '../domain/rights_article.dart';

/// Reads the summary in the app's language. Closing what it sits on stops it.
class ListenButton extends ConsumerStatefulWidget {
  const ListenButton({super.key, required this.article, required this.ur});

  final RightsArticle article;
  final bool ur;

  @override
  ConsumerState<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends ConsumerState<ListenButton> {
  late final ReadAloud _reader = ref.read(readAloudProvider);
  bool _reading = false;
  ReadStart? _problem;

  Future<void> _toggle() async {
    if (_reading) {
      setState(() => _reading = false);
      await _reader.stop();
      return;
    }
    setState(() {
      _reading = true;
      _problem = null;
    });
    final answer = await _reader.read(
      widget.ur ? widget.article.simpleUr : widget.article.simpleEn,
      urdu: widget.ur,
      onEnd: _ended,
    );
    if (!mounted ||
        answer == ReadStart.started ||
        answer == ReadStart.stopped) {
      return;
    }
    setState(() {
      _reading = false;
      _problem = answer;
    });
  }

  void _ended(bool failed) {
    if (!mounted) return;
    setState(() {
      _reading = false;
      _problem = failed ? ReadStart.failed : null;
    });
  }

  @override
  void initState() {
    super.initState();
    _reader;
  }

  @override
  void dispose() {
    unawaited(_reader.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ur = widget.ur;
    final problem = switch (_problem) {
      ReadStart.noVoice =>
        ur
            ? 'اس فون میں اردو آواز موجود نہیں، اس لیے خلاصہ سنایا نہیں جا سکتا۔ فون کی ٹیکسٹ ٹو اسپیچ ترتیبات میں اردو آواز شامل کی جا سکتی ہے۔'
            : 'This phone has no English voice, so the summary cannot be read aloud. A voice can be added in the phone\'s text-to-speech settings.',
      ReadStart.failed =>
        ur
            ? 'خلاصہ سنایا نہیں جا سکا۔ دوبارہ کوشش کریں۔'
            : 'The summary could not be read aloud. Try again.',
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            backgroundColor: DiscoveryStyle.mint(context),
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(48, 48),
          ),
          onPressed: _toggle,
          icon: Icon(_reading ? Icons.stop : Icons.volume_up_outlined),
          label: Text(
            _reading ? (ur ? 'روکیں' : 'Stop') : (ur ? 'سنیں' : 'Listen'),
          ),
        ),
        if (problem != null) ...[
          const SizedBox(height: 6),
          Semantics(liveRegion: true, child: Text(problem)),
        ],
      ],
    );
  }
}
