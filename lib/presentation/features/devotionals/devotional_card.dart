import 'package:material_ui/material_ui.dart';

import '../../../domain/devotionals/entities.dart';
import '../../../domain/user_profile/entities.dart';
import '../../design_system/components.dart';

/// Icon of devotionals (switcher, home preview, a byline without a writer).
const kDevotionalIcon = Icons.auto_stories_outlined;

/// A devotional in the Community tab (design "devotional-card"): the writer,
/// the title and reference, then "Read devotional".
class DevotionalCard extends StatelessWidget {
  const DevotionalCard({
    super.key,
    required this.devotional,
    required this.onTap,
  });

  final Devotional devotional;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final author = devotional.author;
    return Semantics(
      container: true,
      button: true,
      label: [
        'Read devotional: ${devotional.title}',
        if (author != null) 'by ${author.fullName}',
        if (devotional.reference.isNotEmpty) devotional.reference,
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Stack(
          children: [
            // Decorative corner (the design's soft circle).
            Positioned(
              top: -56,
              right: -56,
              child: SizedBox.square(
                dimension: 128,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.sagePale,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DevotionalByline(author: devotional.author),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    devotional.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.headlineSmall,
                  ),
                  if (devotional.reference.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Eyebrow(devotional.reference, color: context.colors.sage),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Read devotional',
                          style: context.text.labelLarge
                              ?.copyWith(color: context.colors.sage),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.colors.sage,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "COMMUNITY DEVOTIONAL" over the writer's name, beside their photo (or
/// initials); just the label beside a book icon when the writer is unknown.
class DevotionalByline extends StatelessWidget {
  const DevotionalByline({
    super.key,
    required this.author,
    this.avatarSize = 40,
    this.date,
  });

  final UserSnippet? author;
  final double avatarSize;

  /// Shown instead of the label (the reading page, whose header says it's a
  /// community devotional).
  final String? date;

  @override
  Widget build(BuildContext context) {
    final author = this.author;
    final label = Text(
      date ?? 'COMMUNITY DEVOTIONAL',
      style: date == null
          ? context.textStyles.eyebrow
              .copyWith(fontSize: 10, color: context.colors.inkSoft)
          : context.text.labelSmall,
    );
    return Row(
      children: [
        if (author == null)
          IconTile(icon: kDevotionalIcon, size: avatarSize)
        else
          AppAvatar(
            imageUrl: author.thumbnailUrl,
            name: author.fullName,
            size: avatarSize,
          ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (author != null) ...[
                if (date == null) ...[label, const SizedBox(height: 2)],
                Text(
                  author.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall
                      ?.copyWith(color: context.colors.ink),
                ),
                if (date != null) ...[const SizedBox(height: 1), label],
              ] else
                label,
            ],
          ),
        ),
      ],
    );
  }
}

/// A devotional on the home screen (design "community-devotional"): "COMMUNITY
/// DEVOTIONAL" and the writer, the title and reference, the opening lines,
/// then "Read & reflect".
class DevotionalPreviewCard extends StatelessWidget {
  const DevotionalPreviewCard({
    super.key,
    required this.devotional,
    required this.onTap,
  });

  final Devotional devotional;
  final VoidCallback onTap;

  /// The reflection on one line, for its first lines.
  static String excerptOf(String body) =>
      body.replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  Widget build(BuildContext context) {
    final author = devotional.author;
    return Semantics(
      container: true,
      button: true,
      label: [
        'Read devotional: ${devotional.title}',
        if (author != null) 'by ${author.fullName}',
        if (devotional.reference.isNotEmpty) devotional.reference,
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        onTap: onTap,
        // In a carousel row of equal cards, "Read & reflect" sits at the
        // foot.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Small, so the writer's name fits beside it three
                    // cards across.
                    Text(
                      'COMMUNITY DEVOTIONAL',
                      style: context.textStyles.eyebrow
                          .copyWith(fontSize: 10, letterSpacing: 1.2),
                    ),
                    if (author != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          author.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: context.text.bodySmall,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  devotional.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.headlineSmall,
                ),
                if (devotional.reference.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Eyebrow(devotional.reference, color: context.colors.sage),
                ],
                const SizedBox(height: 12),
                Text(
                  excerptOf(devotional.body),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.quote
                      .copyWith(color: context.colors.inkSoft),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Column(
                children: [
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Read & reflect',
                            style: context.text.labelLarge
                                ?.copyWith(color: context.colors.sage),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: context.colors.sage,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
