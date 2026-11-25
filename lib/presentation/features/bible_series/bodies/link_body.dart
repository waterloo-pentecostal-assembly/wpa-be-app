import 'package:material_ui/material_ui.dart';

import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/platform/external_links.dart';

/// Optional title and a card that opens the link externally.
class LinkBodyView extends StatelessWidget {
  const LinkBodyView({super.key, required this.body});

  final LinkBody body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (body.title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(body.title, style: context.text.titleLarge),
          ),
        Semantics(
          button: true,
          link: true,
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
            radius: AppRadii.lg,
            onTap: () => openExternal(context, tryParseUri(body.link)),
            child: Row(
              children: [
                const IconTile(icon: Icons.open_in_new_rounded, size: 40),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(body.text, style: context.text.titleSmall),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.sage,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
