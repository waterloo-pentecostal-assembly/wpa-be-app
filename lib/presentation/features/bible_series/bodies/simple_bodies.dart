import 'package:material_ui/material_ui.dart';

import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';

/// Paragraphs of selectable text.
class TextBodyView extends StatelessWidget {
  const TextBodyView({super.key, required this.body});

  final TextBody body;

  @override
  Widget build(BuildContext context) {
    final style = context.text.bodyLarge
        ?.copyWith(height: 1.65, color: context.colors.inkReading);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < body.paragraphs.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.md),
            child: SelectableText(body.paragraphs[i], style: style),
          ),
      ],
    );
  }
}

/// A serif section title within the content.
class TitleBodyView extends StatelessWidget {
  const TitleBodyView({super.key, required this.body});

  final TitleBody body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(body.text, style: context.text.headlineMedium),
    );
  }
}
