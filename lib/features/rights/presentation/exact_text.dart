import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/rights_article.dart';

/// The words of the Article as the official PDF has them, closed until asked
/// for. Nothing is shown for an article without them.
class ExactText extends StatelessWidget {
  const ExactText({super.key, required this.article, required this.ur});
  final RightsArticle article;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    if (article.official.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final page = article.pdfPage;
    // A card paints its own colour, so the tile needs a surface of its own.
    return Material(
      type: MaterialType.transparency,
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          ur ? 'اصل متن' : 'Exact text',
          style: theme.textTheme.labelLarge,
        ),
        children: [
          // The official text is in English in both languages of the app.
          Text(
            article.official,
            textDirection: TextDirection.ltr,
            style: AppTheme.linesOf(urdu: false),
          ),
          const SizedBox(height: 8),
          Text(
            ur
                ? 'ماخذ: آئینِ پاکستان، ستائیسویں ترمیم تک ترمیم شدہ، پی ڈی ایف صفحہ $page۔ متن انگریزی میں ہے۔'
                : 'Source: Constitution of Pakistan, as amended up to the 27th Amendment, PDF page $page.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
