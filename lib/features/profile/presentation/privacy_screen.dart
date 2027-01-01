import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/widgets/haq_widgets.dart';

/// The policy summary, readable before sign-in and without internet.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.privacyPolicy,
      children: [
        for (final (title, body) in [
          (l.policyCollectTitle, l.policyCollect),
          (l.policyUseTitle, l.policyUse),
          (l.policyShareTitle, l.policyShare),
          (l.policyLocationTitle, l.policyLocation),
          (l.policyVoiceTitle, l.policyVoice),
          (l.policyStoreTitle, l.policyStore),
          (l.policyDeleteTitle, l.policyDelete),
          (l.policyLegalTitle, l.policyLegal),
        ])
          HaqCard.column(title: title, children: [Text(body)]),
        if (AppConfig.privacyPolicyUrl.isNotEmpty)
          ActionButton(
            l.openFullPolicy,
            tone: ActionTone.outline,
            onPressed: () async {
              final opened = await ref
                  .read(externalAppsProvider)
                  .web(AppConfig.privacyPolicyUrl);
              if (!opened && context.mounted) {
                showMessage(context, l.noAppFound);
              }
            },
          ),
      ],
    );
  }
}
