import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/audio_player/audio_player_cubit.dart';
import '../../../domain/bible_series/entities.dart';
import '../../../domain/bible_series/progress.dart';
import '../../design_system/components.dart';
import '../../foundation/formatting/dates.dart';
import '../../foundation/navigation/app_navigator.dart';

/// One day of a series as a date card: month, day number and a status mark
/// (check when completed, pencil for a draft, dot for today). Coloured by
/// [status]; filled sage when [selected].
class DayTab extends StatelessWidget {
  const DayTab({
    super.key,
    required this.day,
    required this.status,
    required this.isToday,
    this.selected = false,
  });

  final SeriesContentSnippet day;
  final DayStatus status;
  final bool isToday;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final (bg, border) = selected
        ? (context.colors.sageFill, context.colors.sageFill)
        : switch (status) {
            DayStatus.completed => (
                context.colors.dayCompleted,
                context.colors.sageLine
              ),
            DayStatus.late => (
                context.colors.dayLate,
                context.colors.amberLine
              ),
            DayStatus.neutral => (
                context.colors.dayNeutral,
                context.colors.line
              ),
          };
    final fg = selected ? Colors.white : context.colors.ink;
    final soft = selected ? Colors.white : context.colors.inkSoft;
    final mark = selected
        ? Colors.white
        : status == DayStatus.late
            ? context.colors.amberDeep
            : context.colors.sage;
    return AnimatedContainer(
      duration: AppDurations.fast,
      transform: Matrix4.translationValues(0, selected ? -3 : 0, 0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
        boxShadow: context.colors.shadowSoft,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DateFormats.monthAbbrev(day.date),
              style: context.textStyles.eyebrow
                  .copyWith(fontSize: 10, letterSpacing: 1.2, color: soft),
            ),
            Text(
              DateFormats.dayOfMonth(day.date),
              style: context.text.headlineMedium
                  ?.copyWith(color: fg, height: 1.15),
            ),
            SizedBox(
              height: 16,
              child: Center(
                child: day.isCompleted || day.isDraft
                    ? CompletionStatusIcon(
                        isCompleted: day.isCompleted,
                        isDraft: day.isDraft,
                        size: 14,
                        color: mark,
                      )
                    : isToday
                        ? Semantics(
                            label: 'Today',
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white
                                    : context.colors.amber,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Check when completed, pencil for a draft, nothing otherwise.
class CompletionStatusIcon extends StatelessWidget {
  const CompletionStatusIcon({
    super.key,
    required this.isCompleted,
    required this.isDraft,
    this.size = 15,
    this.color,
  });

  final bool isCompleted;
  final bool isDraft;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.colors.sage;
    if (isCompleted) {
      return Icon(Icons.done_rounded,
          size: size, color: color, semanticLabel: 'Completed');
    }
    if (isDraft) {
      return Icon(Icons.edit_outlined,
          size: size, color: color, semanticLabel: 'Draft');
    }
    return const SizedBox.shrink();
  }
}

/// Icon for a content type label (`READ`, `REFLECT`, ...).
IconData contentTypeIcon(String type) {
  final t = type.toUpperCase();
  if (t.contains('READ') || t.contains('SCRIPTURE')) {
    return Icons.menu_book_outlined;
  }
  if (t.contains('PRAY')) return Icons.favorite_border_rounded;
  if (t.contains('WORSHIP') || t.contains('LISTEN') || t.contains('AUDIO')) {
    return Icons.headphones_outlined;
  }
  if (t.contains('WATCH') || t.contains('VIDEO')) {
    return Icons.play_circle_outline_rounded;
  }
  if (t.contains('JOURNAL') || t.contains('WRITE')) {
    return Icons.edit_note_rounded;
  }
  if (t.contains('REFLECT') || t.contains('MEDITATE')) {
    return Icons.auto_awesome_outlined;
  }
  return Icons.article_outlined;
}

/// A content of a day (e.g. READ) as an engagement card, with playing and
/// completion indicators.
class ContentRow extends StatelessWidget {
  const ContentRow({super.key, required this.seriesId, required this.content});

  final String seriesId;
  final AvailableContentType content;

  @override
  Widget build(BuildContext context) {
    final isPlaying = context.select(
      (AudioPlayerCubit c) => c.state.isPlayingContent(content.contentId),
    );
    final done = content.isCompleted;
    final meta = isPlaying
        ? 'Playing now'
        : done
            ? 'Completed'
            : content.isDraft
                ? 'Draft saved'
                : 'Tap to begin';
    return AppCard(
      padding: EdgeInsets.zero,
      color: done ? context.colors.sageWash : null,
      borderColor: done ? context.colors.sageLine : null,
      radius: 18,
      onTap: () => context.navigator.openContent(
        seriesId: seriesId,
        contentId: content.contentId,
        contentType: content.seriesContentType,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight:
              MediaQuery.textScalerOf(context).scale(AppSizes.contentRowHeight),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              IconTile(icon: contentTypeIcon(content.seriesContentType)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      content.seriesContentType,
                      style: context.text.titleMedium
                          ?.copyWith(letterSpacing: 1.1),
                    ),
                    const SizedBox(height: 2),
                    Text(meta, style: context.text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isPlaying)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.play_arrow_outlined,
                    color: context.colors.sage,
                    semanticLabel: 'Playing',
                  ),
                ),
              if (done)
                Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    color: context.colors.sageFill,
                    shape: BoxShape.circle,
                  ),
                  child: const CompletionStatusIcon(
                    isCompleted: true,
                    isDraft: false,
                    size: 15,
                    color: Colors.white,
                  ),
                )
              else if (content.isDraft)
                const CompletionStatusIcon(
                  isCompleted: false,
                  isDraft: true,
                  size: 18,
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.colors.inkFaint,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Choose your way to engage" / "Day N is complete" note under the cards.
class DayCompletionNote extends StatelessWidget {
  const DayCompletionNote({
    super.key,
    required this.dayNumber,
    required this.day,
  });

  final int dayNumber;
  final SeriesContentSnippet day;

  @override
  Widget build(BuildContext context) {
    final total = day.availableContentTypes.length;
    final checked =
        day.availableContentTypes.where((c) => c.isCompleted).length;
    final complete = day.isCompleted || checked > 0;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: complete ? context.colors.sagePale : null,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(
          color: complete ? context.colors.sageLine : context.colors.inputLine,
        ),
      ),
      child: Row(
        children: [
          IconTile(
            icon: complete ? Icons.done_rounded : Icons.auto_awesome_outlined,
            size: 36,
            background:
                complete ? context.colors.surface : context.colors.sagePale,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  complete
                      ? 'Day $dayNumber is complete'
                      : 'Choose your way to engage',
                  style: context.text.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  !complete
                      ? 'Complete any one engagement to finish the day.'
                      : checked > 0
                          ? '$checked of $total engagements checked'
                          : 'Well done.',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
