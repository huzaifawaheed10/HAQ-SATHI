import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/city_field.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../core/places/cities.dart';
import '../../auth/data/supabase_authentication_repository.dart';
import '../../auth/domain/oauth_attempt.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/supabase_citizen_profile_repository.dart';
import '../domain/citizen_profile.dart';

/// Shown to a citizen right after sign-in. It asks for a name and a city once,
/// and only when no name is saved. The Lawyer card goes on to the
/// application instead.
class AboutYouScreen extends ConsumerStatefulWidget {
  const AboutYouScreen({super.key});

  @override
  ConsumerState<AboutYouScreen> createState() => _AboutYouScreenState();
}

class _AboutYouScreenState extends ConsumerState<AboutYouScreen> {
  final _name = TextEditingController();
  final _city = TextEditingController();
  bool _ready = false, _busy = false, _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(Future.microtask(_start));
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  String? get _userId => switch (ref.read(authenticationControllerProvider)) {
    AuthenticationAuthenticated(:final identity) => identity.userId,
    _ => null,
  };

  Future<void> _start() async {
    if (!mounted) return;
    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) return;
    if (auth.attempt?.intent == RegistrationIntent.lawyer) {
      return _finish(lawyerApplicationPath);
    }
    CitizenProfile? profile;
    try {
      profile = await ref
          .read(citizenProfileRepositoryProvider)
          .load(auth.identity.userId);
    } catch (_) {
      // The form still works, and "Skip for now" always does.
    }
    if (!mounted || _userId != auth.identity.userId) return;
    if (profile?.displayName?.trim().isNotEmpty ?? false) {
      return _finish('/');
    }
    _name.text = ref.read(suggestedNameProvider) ?? '';
    _city.text = profile?.city ?? '';
    setState(() => _ready = true);
  }

  /// The sign-in is dealt with, so this page is not shown for it again.
  Future<void> _finish(String target) async {
    final router = GoRouter.of(context);
    await ref
        .read(authenticationControllerProvider.notifier)
        .clearRegistrationIntent();
    router.go(target);
  }

  Future<void> _save() async {
    final userId = _userId;
    final name = _name.text.trim();
    if (userId == null || name.isEmpty || !CitizenProfile.validText(name)) {
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    final city = cityToStore(_city.text).trim();
    try {
      await ref
          .read(citizenProfileRepositoryProvider)
          .updateDetails(
            userId,
            displayName: name,
            city: city.isEmpty ? null : city,
          );
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) await _finish('/');
  }

  @override
  Widget build(BuildContext context) {
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    String t(String en, String urdu) => ur ? urdu : en;
    final title = t('About you', 'آپ کے بارے میں');
    return EntryPage(
      title: title,
      compactHeader: true,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      children: [
        if (!_ready)
          const Center(child: CircularProgressIndicator())
        else ...[
          Text(
            t(
              'A lawyer sees your name and city when you send a request.',
              'درخواست بھیجنے پر وکیل آپ کا نام اور شہر دیکھتا ہے۔',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: _name,
            enabled: !_busy,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: t('Your name', 'آپ کا نام')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          CityField(
            controller: _city,
            label: t('City', 'شہر'),
            enabled: !_busy,
            maxLength: 120,
          ),
          const SizedBox(height: 16),
          if (_failed) ...[
            Text(
              t(
                'Could not save. Check your connection and try again.',
                'محفوظ نہیں ہو سکا۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔',
              ),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          if (_busy) const LinearProgressIndicator(),
          FilledButton(
            onPressed: _busy || _name.text.trim().isEmpty ? null : _save,
            child: Text(t('Save and continue', 'محفوظ کریں اور آگے بڑھیں')),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _busy ? null : () => _finish('/'),
            child: Text(t('Skip for now', 'ابھی چھوڑیں')),
          ),
          TextButton(
            onPressed: _busy ? null : () => _finish(lawyerApplicationPath),
            child: Text(t('I am a lawyer', 'میں وکیل ہوں')),
          ),
        ],
      ],
    );
  }
}
