import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/bible/scripture_cubit.dart';
import '../../../../application/common/load_status.dart';
import '../../../../domain/bible/entities.dart';
import '../../../../domain/featured_content/entities.dart';
import '../../../../domain/user_profile/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/navigation/app_navigator.dart';

/// The home card of a featured item, for the [ScriptureCubit] above (which
/// reads its passage). Tapping it opens the featured content screen.
///
/// Given a bounded height (in the carousel, every card is as tall as the
/// tallest), the reference and Save sit at the bottom.
class FeaturedContentCard extends StatelessWidget {
  const FeaturedContentCard({super.key, required this.item});

  final FeaturedContent item;

  @override
  Widget build(BuildContext context) => switch (item) {
        final FeaturedVerse verse => FeaturedVerseCard(verse: verse),
        final PastorsEncouragement e => PastorsEncouragementCard(item: e),
      };
}

/// The featured verse's text (in the user's version), a snippet of its note,
/// its reference and Save.
class FeaturedVerseCard extends StatelessWidget {
  const FeaturedVerseCard({super.key, required this.verse});

  final FeaturedVerse verse;

  @override
  Widget build(BuildContext context) {
    final load = context.select(
      (ScriptureCubit c) => c.state.passages[verse.passageId],
    );
    final passage = load?.passage;
    return AppCard(
      color: context.colors.sagePale,
      borderColor: context.colors.sageLine,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(22, 22, 18, 18),
      onTap: () => context.navigator.openFeaturedContent(verse.id),
      child: Stack(
        // The quote mark reaches into the card's padding.
        clipBehavior: Clip.none,
        children: [
          const Positioned(top: -22, right: -2, child: _QuoteMark()),
          _CardLayout(
            reference: verse.reference,
            children: [
              Padding(
                // Clear of the quote mark.
                padding: const EdgeInsets.only(right: 44),
                child: switch (load?.status) {
                  LoadStatus.success when passage != null =>
                    _VerseText(passage),
                  LoadStatus.failure => const SizedBox.shrink(),
                  _ => const _VerseTextPlaceholder(),
                },
              ),
              if (verse.note.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  verse.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium
                      ?.copyWith(color: context.colors.inkSoft),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// A pastor's encouragement: who wrote it, its title, a snippet of the
/// message, its reference and Save.
class PastorsEncouragementCard extends StatelessWidget {
  const PastorsEncouragementCard({super.key, required this.item});

  final PastorsEncouragement item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: context.colors.amberPale,
      borderColor: context.colors.amberLine,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(22, 20, 18, 18),
      onTap: () => context.navigator.openFeaturedContent(item.id),
      child: _CardLayout(
        reference: item.reference,
        children: [
          PastorByline(author: item.author),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style:
                context.text.headlineSmall?.copyWith(color: context.colors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium
                ?.copyWith(color: context.colors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// `PASTOR'S ENCOURAGEMENT` (unless [showLabel] is false) over the pastor's
/// name, beside their photo (or initials). Just the label when the pastor is
/// unknown.
class PastorByline extends StatelessWidget {
  const PastorByline({
    super.key,
    required this.author,
    this.avatarSize = 36,
    this.showLabel = true,
  });

  final UserSnippet? author;
  final double avatarSize;

  /// False where the screen already says it's a pastor's encouragement.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final label =
        Eyebrow("Pastor's encouragement", color: context.colors.amberDeep);
    final author = this.author;
    if (author == null) return showLabel ? label : const SizedBox.shrink();
    return Row(
      children: [
        AppAvatar(
          imageUrl: author.thumbnailUrl,
          name: author.fullName,
          size: avatarSize,
          borderColor: context.colors.amberLine,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showLabel) ...[label, const SizedBox(height: 2)],
              Text(
                author.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall
                    ?.copyWith(color: context.colors.ink),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [children], then the reference and Save, pushed to the bottom when the
/// card is taller than its content.
class _CardLayout extends StatelessWidget {
  const _CardLayout({required this.reference, required this.children});

  final String reference;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      // Fills a bounded height (the carousel); shrinks to fit otherwise.
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Row(
            children: [
              Expanded(child: Eyebrow(reference, color: context.colors.sage)),
              const SizedBox(width: AppSpacing.sm),
              const _SaveButton(),
            ],
          ),
        ),
      ],
    );
  }
}

/// The passage's verses as one quotation, without verse numbers (at most
/// four lines on the card).
class _VerseText extends StatelessWidget {
  const _VerseText(this.passage);

  final BiblePassage passage;

  @override
  Widget build(BuildContext context) {
    final text = [
      for (final id in passage.verseIds)
        if (passage.verseText(id) case final t when t.isNotEmpty) t,
    ].join(' ');
    return Text(
      text,
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
      style: context.textStyles.reading.copyWith(
        fontSize: 22,
        height: 1.4,
        color: context.colors.ink,
      ),
    );
  }
}

class _VerseTextPlaceholder extends StatelessWidget {
  const _VerseTextPlaceholder();

  @override
  Widget build(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(22);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlaceholderBox(height: line, radius: AppRadii.sm),
        const SizedBox(height: 10),
        FractionallySizedBox(
          widthFactor: 0.6,
          child: PlaceholderBox(height: line, radius: AppRadii.sm),
        ),
      ],
    );
  }
}

/// The large opening quotation mark in the verse card's corner.
class _QuoteMark extends StatelessWidget {
  const _QuoteMark();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Text(
        '“',
        style: context.textStyles.reading.copyWith(
          fontSize: 132,
          height: 1,
          color: context.colors.sageSoft,
        ),
      ),
    );
  }
}

/// `+ Save` / `✓ Saved`: saves the whole passage as the reader does (or
/// removes it, confirming first when a saved verse has a note). Hidden until
/// the passage has loaded.
class _SaveButton extends StatelessWidget {
  const _SaveButton();

  Future<void> _toggle(BuildContext context) async {
    final cubit = context.read<ScriptureCubit>();
    final state = cubit.state;
    if (state.isAllSaved) {
      final withNotes = [
        for (final v in state.passageSavedVerses)
          if (v.hasNote) v.reference,
      ];
      if (withNotes.isNotEmpty) {
        final confirmed = await showConfirmDialog(
          context,
          title: 'Remove saved verses',
          message: 'Your note on ${withNotes.join(', ')} will be deleted too.',
          destructive: true,
        );
        if (!confirmed) return;
      }
    }
    await cubit.toggleSaveAll();
  }

  @override
  Widget build(BuildContext context) {
    final (loaded, saved) = context.select((ScriptureCubit c) {
      final s = c.state;
      return (s.allVerseIds.isNotEmpty, s.isAllSaved);
    });
    if (!loaded) return const SizedBox.shrink();
    return Material(
      color: saved
          ? context.colors.sageFill
          : context.colors.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: () => _toggle(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                saved ? Icons.check_rounded : Icons.add_rounded,
                size: 18,
                color: saved ? Colors.white : context.colors.sage,
              ),
              const SizedBox(width: 6),
              Text(
                saved ? 'Saved' : 'Save',
                style: context.textStyles.buttonSmall.copyWith(
                  fontSize: 13,
                  color: saved ? Colors.white : context.colors.sage,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
