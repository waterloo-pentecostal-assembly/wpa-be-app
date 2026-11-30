import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/links/links_cubit.dart';
import '../../../design_system/components.dart';
import '../../../foundation/platform/external_links.dart';

/// Small home card that opens the giving page externally: `give_link` from
/// the links doc ([LinksCubit], app scope), or [fallbackUrl] when it is
/// missing or unparsable. A failure shows the `Error opening page` toast.
class GiveCard extends StatelessWidget {
  const GiveCard({super.key, required this.fallbackUrl});

  final String fallbackUrl;

  void _open(BuildContext context) {
    final link = context.read<LinksCubit>().state.links.giveLink;
    openExternal(context, tryParseUri(link) ?? Uri.parse(fallbackUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: AppCard(
        onTap: () => _open(context),
        child: Row(
          children: [
            IconTile(
              icon: Icons.volunteer_activism_outlined,
              color: context.colors.amberDeep,
              background: context.colors.amberPale,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Give', style: context.text.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Support the ministry with a gift.',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.open_in_new_rounded,
              size: 20,
              color: context.colors.sage,
            ),
          ],
        ),
      ),
    );
  }
}
