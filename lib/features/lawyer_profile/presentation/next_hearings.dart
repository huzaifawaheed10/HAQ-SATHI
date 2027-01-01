import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/mid_dot.dart';
import '../../cases/domain/case_progress.dart';
import '../data/lawyer_work_repository.dart';

/// The hearings of open cases that are still to come, soonest first.
List<({DateTime at, LawyerWorkItem item})> hearingsToCome(
  List<LawyerWorkItem> cases,
  DateTime now,
) => [
  for (final item in cases)
    if (item.hearingAt case final at?
        when at.isAfter(now) &&
            CaseStage.parse(item.status) != CaseStage.closed)
      (at: at, item: item),
]..sort((a, b) => a.at.compareTo(b.at));

/// The time until a hearing of the next 24 hours: full hours, and minutes in
/// the last one. Null for any other hearing.
String? timeToHearing(DateTime hearingAt, DateTime now, {required bool ur}) {
  final left = hearingAt.difference(now);
  if (left <= Duration.zero || left > const Duration(hours: 24)) return null;
  final hours = left.inHours;
  if (hours > 0) {
    if (ur) return '$hours گھنٹے';
    return hours == 1 ? '1 hour' : '$hours hours';
  }
  final minutes = math.max(1, left.inMinutes);
  if (ur) return '$minutes منٹ';
  return minutes == 1 ? '1 minute' : '$minutes minutes';
}

/// The hearing of the next 24 hours in large letters, for the top of design
/// frame S03.
String? nextHearingLabel(DateTime hearingAt, DateTime now, {required bool ur}) {
  final left = timeToHearing(hearingAt, now, ur: ur);
  if (left == null) return null;
  return ur ? '$left میں\nسماعت' : 'Hearing in\n$left';
}

/// Case and court of a hearing.
List<String> hearingPlace(LawyerWorkItem item, {required bool ur}) => [
  for (final part in [item.title, ?item.court]) ur ? isolated(part) : part,
];

/// Builds its page anew every minute, for the time that is left.
class EveryMinute extends StatefulWidget {
  const EveryMinute({super.key, required this.builder});
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<EveryMinute> createState() => _EveryMinuteState();
}

class _EveryMinuteState extends State<EveryMinute> {
  late final Timer _everyMinute;

  @override
  void initState() {
    super.initState();
    _everyMinute = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _everyMinute.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}

/// The other hearings of the next 24 hours. The first one stands in large
/// letters at the top of the page.
class NextHearings extends StatelessWidget {
  const NextHearings(this.hearings, {super.key, required this.now});
  final List<({DateTime at, LawyerWorkItem item})> hearings;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final texts = Theme.of(context).textTheme;
    return HaqRows([
      for (final (:at, :item) in hearings)
        if (timeToHearing(at, now, ur: ur) case final left?)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ur
                        ? 'یاد دہانی: $left میں سماعت'
                        : 'Reminder: Hearing in $left',
                    style: texts.titleSmall,
                  ),
                  Text(
                    hearingPlace(item, ur: ur).join(midDot),
                    style: texts.bodySmall!.copyWith(
                      color: HaqPalette.of(context).mute,
                    ),
                  ),
                ],
              ),
            ),
          ),
    ]);
  }
}
