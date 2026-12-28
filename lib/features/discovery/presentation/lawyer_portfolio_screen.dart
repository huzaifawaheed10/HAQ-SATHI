import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi, NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart' show isUrduContext;
import '../../../core/places/cities.dart';
import '../../../core/platform/external_app.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lawyer_profile/presentation/free_consultation.dart';
import '../domain/lawyer_directory.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';
import 'open_request.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';

/// Passes the lawyer's public display name to the request screen as plain text.
String _lawyerQuery(String? name) {
  final value = name?.trim() ?? '';
  return value.isEmpty ? '' : '?lawyer=${Uri.encodeQueryComponent(value)}';
}

class LawyerPortfolioScreen extends ConsumerWidget {
  const LawyerPortfolioScreen({super.key, required this.lawyerId});
  final String lawyerId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context);
    final provider = lawyerPortfolioProvider((
      owner: owner,
      lawyerId: lawyerId,
    ));
    final state = ref.watch(provider);
    final portfolio = state.isLoading || state.hasError ? null : state.value;
    return EntryPage(
      title: text.portfolioTitle,
      compactHeader: true,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: text.portfolioTitle, pill: null),
      bottomNavigationBar: const CitizenDiscoveryNavigation(),
      children: [
        if (state.isLoading) ...[
          const LinearProgressIndicator(),
          Text(text.portfolioLoading),
        ] else if (state.hasError) ...[
          EntryCard(child: Text(text.portfolioError)),
          OutlinedButton(
            onPressed: () => ref.invalidate(provider),
            child: Text(text.retry),
          ),
        ] else if (portfolio == null)
          EntryCard(child: Text(text.portfolioUnavailable))
        else
          _PortfolioDetails(
            key: ValueKey((owner, lawyerId)),
            portfolio: portfolio,
          ),
        TextButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(lawyerDirectoryPath);
            }
          },
          child: Text(MaterialLocalizations.of(context).backButtonTooltip),
        ),
      ],
    );
  }
}

FutureProvider<bool> _openFor(WidgetRef ref, String lawyerId) =>
    openRequestProvider((
      owner: ref.watch(directoryOwnerProvider)!,
      lawyerId: lawyerId,
    ));

class _PortfolioDetails extends ConsumerWidget {
  const _PortfolioDetails({super.key, required this.portfolio});
  final LawyerPortfolio portfolio;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lawyer = portfolio.summary;
    final name = lawyer.name?.trim();
    final displayName = name == null || name.isEmpty
        ? text.directoryUnnamed
        : name;
    final categories = lawyer.categories
        .map(
          (category) =>
              category.label(Localizations.localeOf(context).languageCode),
        )
        .toList();
    final directions = portfolio.directionsUri;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DiscoveryStyle.initials(context, name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(displayName, style: theme.textTheme.titleLarge),
                        DiscoveryStyle.badge(context, text.portfolioVerified),
                        if (lawyer.city?.trim().isNotEmpty == true)
                          Text(
                            cityLabel(
                              lawyer.city!,
                              urdu: isUrduContext(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  DiscoveryStyle.badge(
                    context,
                    lawyer.available
                        ? text.portfolioAvailable
                        : text.portfolioNotAvailable,
                  ),
                  if (lawyer.proBono)
                    DiscoveryStyle.badge(context, text.directoryProBono),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _metric(
                  context,
                  text.portfolioYearsValue(lawyer.experienceYears),
                  text.portfolioExperienceLabel,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  context,
                  lawyer.feePaisa == 0
                      ? freeConsultationLabel(isUrduContext(context))
                      : text.portfolioFeeValue(
                          NumberFormat.decimalPattern(
                            Localizations.localeOf(context).toString(),
                          ).format((lawyer.feePaisa / 100).round()),
                        ),
                  text.portfolioConsultationLabel,
                ),
              ),
            ],
          ),
        ),
        if (portfolio.bio?.trim().isNotEmpty == true)
          _section(context, text.portfolioAbout, [
            _profileText(portfolio.bio!),
          ]),
        if (categories.isNotEmpty)
          _section(context, text.directoryCategories, [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final category in categories) Chip(label: Text(category)),
              ],
            ),
          ]),
        if (portfolio.courts.isNotEmpty || lawyer.languages.isNotEmpty)
          _section(context, text.portfolioCourtsLanguages, [
            for (final court in portfolio.courts) Text(court),
            if (lawyer.languages.isNotEmpty)
              Text(
                lawyer.languages
                    .map(
                      (code) => switch (code) {
                        'en' => text.directoryEnglish,
                        'ur' => text.directoryUrdu,
                        'ps' => text.directoryPashto,
                        _ => code,
                      },
                    )
                    .join(' · '),
              ),
          ]),
        if (portfolio.education?.trim().isNotEmpty == true)
          _section(context, text.portfolioEducation, [
            _profileText(portfolio.education!),
          ]),
        if (portfolio.caseHighlights?.trim().isNotEmpty == true)
          _section(context, text.portfolioHighlights, [
            _profileText(portfolio.caseHighlights!),
          ]),
        if (portfolio.officeAddress?.trim().isNotEmpty == true ||
            portfolio.officeHours?.trim().isNotEmpty == true ||
            directions != null)
          _section(context, text.portfolioOffice, [
            if (portfolio.officeAddress?.trim().isNotEmpty == true)
              SelectableText(
                portfolio.officeAddress!,
                textDirection: _directionOf(portfolio.officeAddress!),
              ),
            if (portfolio.officeHours?.trim().isNotEmpty == true)
              _profileText(portfolio.officeHours!),
            if (directions != null)
              OutlinedButton(
                onPressed: () async {
                  bool opened = false;
                  try {
                    opened = await ref.read(externalAppProvider)(directions);
                  } catch (_) {
                    /* External handler unavailable. */
                  }
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(text.portfolioDirectionsError)),
                    );
                  }
                },
                child: Text(text.portfolioDirections),
              ),
            if (directions == null) Text(text.portfolioNoPin),
          ]),
        const SizedBox(height: 12),
        EntryCard(child: Text(text.portfolioPhonePrivacy)),
        const SizedBox(height: 12),
        if (ref.watch(_openFor(ref, lawyer.id)).value ?? false)
          FilledButton(
            onPressed: () => context.go(citizenHistoryPath),
            child: Text(
              isUrduContext(context)
                  ? 'اپنی درخواست دیکھیں'
                  : 'View your request',
            ),
          )
        else if (lawyer.available)
          FilledButton(
            onPressed: () => context.push(
              '$lawyerDirectoryPath/${Uri.encodeComponent(lawyer.id)}/request${_lawyerQuery(lawyer.name)}',
            ),
            child: Text(
              Localizations.localeOf(context).languageCode == 'ur'
                  ? 'درخواست بھیجیں'
                  : 'Send Request',
            ),
          ),
        OutlinedButton(
          onPressed: () => context.push(
            '$lawyerDirectoryPath/${Uri.encodeComponent(lawyer.id)}/report',
          ),
          child: Text(
            Localizations.localeOf(context).languageCode == 'ur'
                ? 'وکیل کی شکایت'
                : 'Report Lawyer',
          ),
        ),
        BlockButton(
          target: LawyerTarget(lawyer.id),
          onBlocked: () => context.go(lawyerDirectoryPath),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      );

  Widget _metric(BuildContext context, String value, String label) => EntryCard(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFamily: 'PlusJakartaSans',
            fontFamilyFallback: const ['NotoNastaliqUrdu'],
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

Widget _profileText(String value) =>
    Text(value, textDirection: _directionOf(value), textAlign: TextAlign.start);

/// A lawyer writes in English or in Urdu, whatever the app language is.
TextDirection _directionOf(String value) =>
    Bidi.detectRtlDirectionality(value) ? TextDirection.rtl : TextDirection.ltr;
