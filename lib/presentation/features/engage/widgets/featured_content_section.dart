import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/bible/scripture_cubit.dart';
import '../../../../application/featured_content/featured_content_cubit.dart';
import '../../../../domain/featured_content/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/feedback/toast.dart';
import 'featured_content_cards.dart';

/// "A moment to pause": what is featured now (from the [FeaturedContentCubit]
/// above), followed by [spacing]. One card, or a carousel of several. Nothing
/// at all while it loads, when nothing is featured or when it can't be
/// loaded.
class FeaturedContentSection extends StatelessWidget {
  const FeaturedContentSection({super.key, this.spacing = AppSpacing.xxl});

  /// Space below the section, only when it is shown.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeaturedContentCubit, FeaturedContentState>(
      builder: (context, state) {
        final cubit = context.read<FeaturedContentCubit>();
        final items = [
          for (final item in state.items)
            if (cubit.scriptureFor(item) case final scripture?)
              (item: item, scripture: scripture),
        ];
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                eyebrow: 'A moment to pause',
                title: switch (items) {
                  [(item: FeaturedVerse(), scripture: _)] => 'Featured verse',
                  [(item: PastorsEncouragement(), scripture: _)] =>
                    "Pastor's encouragement",
                  _ => 'Featured',
                },
                padding: const EdgeInsets.only(bottom: 12),
              ),
              if (items.length == 1)
                _LiveCard(items.single.item, items.single.scripture)
              else
                // Several: one card with the next peeking in on phones, two
                // side by side from 640 wide; all as tall as the tallest.
                CardCarousel(
                  itemCount: items.length,
                  itemBuilder: (_, i) =>
                      _LiveCard(items[i].item, items[i].scripture),
                  // Measured copies: no toasts.
                  sizerBuilder: (_, i) => BlocProvider.value(
                    value: items[i].scripture,
                    child: FeaturedContentCard(item: items[i].item),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A card shown to the user: it also shows its reader's messages (saved,
/// removed, errors) as toasts.
class _LiveCard extends StatelessWidget {
  const _LiveCard(this.item, this.scripture);

  final FeaturedContent item;
  final ScriptureCubit scripture;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: scripture,
      child: BlocListener<ScriptureCubit, ScriptureState>(
        listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
        listener: (context, state) => state.messageIsError
            ? AppToast.error(context, state.message!)
            : AppToast.info(context, state.message!),
        child: FeaturedContentCard(item: item),
      ),
    );
  }
}
