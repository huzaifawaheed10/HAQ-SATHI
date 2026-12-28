import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../router/route_access.dart';

class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => context.push(privacyPolicyPath),
    child: Text(AppLocalizations.of(context).privacyPolicy),
  );
}

class TermsLink extends StatelessWidget {
  const TermsLink({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => context.push(termsPath),
    child: Text(AppLocalizations.of(context).termsTitle),
  );
}
