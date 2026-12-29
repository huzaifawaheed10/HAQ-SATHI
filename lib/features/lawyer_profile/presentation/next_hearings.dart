import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/feedback_states.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/app_theme.dart';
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

/// Whether [NextHearings] has something to say.
bool hasNextHearing(List<LawyerWorkItem> cases) {
  final now = DateTime.now();
  return hearingsToCome(
    cases,
    now,
  ).any((hearing) => timeToHearing(hearing.at, now, ur: false) != null);
}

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

/// The reminder on top of design frame S03: one for each hearing of the next
/// 24 hours. The time left is told anew every minute.
class NextHearings extends StatefulWidget {
  const NextHearings({super.key, required this.cases});
  final List<LawyerWorkItem> cases;

  @override
  State<NextHearings> createState() => _NextHearingsState();
}

class _NextHearingsState extends State<NextHearings> {
  late final Timer _everyMinute;

  /// Cream in both themes, as the other notices are, so its letters are dark
  /// in both.
  static const _cream = Color(0xFFFBF3DC);
  static const _ink = Color(0xFF5D4307);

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
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final (:at, :item) in hearingsToCome(widget.cases, now))
          if (timeToHearing(at, now, ur: ur) case final left?)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: _cream,
                  border: BorderDirectional(
                    start: BorderSide(color: AppTheme.antiqueGold, width: 4),
                  ),
                ),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ur
                            ? 'یاد دہانی: $left میں سماعت'
                            : 'Reminder: Hearing in $left',
                        style: text.bodyMedium?.copyWith(
                          color: _ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        [
                          item.title,
                          ?item.court,
                        ].map((part) => ur ? isolated(part) : part).join(' · '),
                        style: text.bodySmall?.copyWith(color: _ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
