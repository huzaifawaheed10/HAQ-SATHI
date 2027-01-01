import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/widgets/haq_widgets.dart';
import 'session_providers.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 20,
        children: [
          const BrandTitle(),
          CircularProgressIndicator(semanticsLabel: context.l10n.loading),
        ],
      ),
    ),
  );
}

/// Signed in, but the account state could not be loaded.
class AccountUnavailableScreen extends ConsumerWidget {
  const AccountUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HaqScaffold(
    titleWidget: const BrandTitle(),
    children: [
      ErrorState(
        ref.watch(sessionProvider).value?.error ?? Object(),
        onRetry: () => ref.invalidate(sessionProvider),
      ),
      ActionButton(
        context.l10n.openRights,
        tone: ActionTone.soft,
        onPressed: () async => context.go('/rights'),
      ),
      const SignOutButton(),
    ],
  );
}

class DeactivatedScreen extends StatelessWidget {
  const DeactivatedScreen({super.key});

  @override
  Widget build(BuildContext context) => HaqScaffold(
    titleWidget: const BrandTitle(),
    children: [
      MessageState(
        icon: LucideIcons.ban,
        title: context.l10n.deactivatedTitle,
        message: context.l10n.deactivatedBody,
      ),
      const SignOutButton(),
      TextButton(
        onPressed: () => context.push('/delete-account'),
        child: Text(context.l10n.deleteAccount),
      ),
    ],
  );
}

class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ActionButton(
    context.l10n.signOut,
    tone: ActionTone.outline,
    icon: LucideIcons.logOut,
    onPressed: ref.read(sessionActionsProvider).signOut,
  );
}

class SignInPrompt extends StatelessWidget {
  const SignInPrompt({super.key});

  @override
  Widget build(BuildContext context) => MessageState(
    icon: LucideIcons.lock,
    title: context.l10n.signInNeeded,
    message: context.l10n.signInNeededBody,
    action: FilledButton(
      onPressed: () => context.push('/auth'),
      child: Text(context.l10n.signIn),
    ),
  );
}
