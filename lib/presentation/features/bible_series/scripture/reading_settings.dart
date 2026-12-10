import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/appearance/appearance_cubit.dart';
import '../../../../domain/appearance/entities.dart';
import '../../../../domain/appearance/rules.dart';
import '../../../design_system/components.dart';

/// The Bible reader's text styles with the user's text size and line
/// spacing (Aa in the reader toolbar). Expects the app-scope
/// [AppearanceCubit].
class ReadingStyles {
  const ReadingStyles({
    required this.scale,
    required this.reading,
    required this.verseNumber,
    required this.heading,
    required this.reference,
  });

  /// Rebuilds [context] when the reading settings change.
  factory ReadingStyles.of(BuildContext context) {
    final (scale, spacing) = context.select(
      (AppearanceCubit c) =>
          (c.state.readingTextScale, c.state.readingLineSpacing),
    );
    return ReadingStyles.from(context, scale: scale, spacing: spacing);
  }

  factory ReadingStyles.from(
    BuildContext context, {
    required double scale,
    required ReadingLineSpacing spacing,
  }) {
    TextStyle scaled(TextStyle? style, double fallback) =>
        (style ?? const TextStyle())
            .copyWith(fontSize: (style?.fontSize ?? fallback) * scale);
    return ReadingStyles(
      scale: scale,
      reading: scaled(context.textStyles.reading, 19)
          .copyWith(height: spacing.height),
      verseNumber: scaled(context.textStyles.verseNumber, 11),
      heading: scaled(context.text.titleSmall, 15)
          .copyWith(color: context.colors.inkSoft),
      reference: scaled(context.text.headlineSmall, 24),
    );
  }

  /// Multiple of the reading style's size (one of [kReadingTextScales]).
  final double scale;

  /// Verse text.
  final TextStyle reading;

  /// Small verse numbers before each verse.
  final TextStyle verseNumber;

  /// Section headings inside a passage.
  final TextStyle heading;

  /// The passage reference above it ("John 3:16–21").
  final TextStyle reference;
}

/// "Aa" pill in the reader toolbar; opens [showReadingSettings].
class ReadingSettingsButton extends StatelessWidget {
  const ReadingSettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Text size and spacing',
      onTap: () => showReadingSettings(context),
      excludeSemantics: true,
      child: Material(
        color: context.colors.surface,
        shape: StadiumBorder(side: BorderSide(color: context.colors.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => showReadingSettings(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(
              'Aa',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: kSerifFont,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.1,
                color: context.colors.sage,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet with the reader's text size (A− / A+) and line spacing,
/// and a sample verse that shows both. Changes apply (and are saved) at
/// once, so the passage behind updates too.
Future<void> showReadingSettings(BuildContext context) {
  final cubit = context.read<AppearanceCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: const ReadingSettingsSheet(),
    ),
  );
}

/// The content of [showReadingSettings]. Expects an [AppearanceCubit].
class ReadingSettingsSheet extends StatelessWidget {
  const ReadingSettingsSheet({super.key});

  /// Public domain (KJV), so it can be shown whatever version is selected.
  static const sample = 'For God so loved the world, that he gave his only '
      'begotten Son, that whosoever believeth in him should not perish, but '
      'have everlasting life.';

  static String sizeLabel(double scale) => scale == kDefaultReadingTextScale
      ? 'Default'
      : '${(scale * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppearanceCubit>().state;
    final cubit = context.read<AppearanceCubit>();
    final styles = ReadingStyles.from(
      context,
      scale: state.readingTextScale,
      spacing: state.readingLineSpacing,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Text', style: context.text.titleMedium),
              ),
              if (!state.isDefaultReading)
                LinkButton(
                  label: 'Reset',
                  icon: Icons.restart_alt_rounded,
                  onPressed: cubit.resetReading,
                ),
            ],
          ),
          const LabeledDivider('Size'),
          Row(
            children: [
              CircleIconButton(
                icon: Icons.text_decrease_rounded,
                tooltip: 'Smaller text',
                onPressed:
                    state.canShrinkReadingText ? cubit.shrinkReadingText : null,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      sizeLabel(state.readingTextScale),
                      key: const Key('reading-size-label'),
                      style: context.text.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    _SizeDots(selected: state.readingTextScale),
                  ],
                ),
              ),
              CircleIconButton(
                icon: Icons.text_increase_rounded,
                tooltip: 'Larger text',
                onPressed: state.canEnlargeReadingText
                    ? cubit.enlargeReadingText
                    : null,
              ),
            ],
          ),
          const LabeledDivider('Line spacing'),
          SegmentedTabs<ReadingLineSpacing>(
            selected: state.readingLineSpacing,
            onChanged: cubit.setReadingLineSpacing,
            options: const [
              SegmentOption(
                value: ReadingLineSpacing.compact,
                label: 'Compact',
                icon: Icons.density_small_rounded,
              ),
              SegmentOption(
                value: ReadingLineSpacing.standard,
                label: 'Default',
                icon: Icons.density_medium_rounded,
              ),
              SegmentOption(
                value: ReadingLineSpacing.relaxed,
                label: 'Relaxed',
                icon: Icons.density_large_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: context.colors.line),
            ),
            child: Text.rich(
              TextSpan(
                style: styles.reading,
                children: [
                  TextSpan(text: '16 ', style: styles.verseNumber),
                  const TextSpan(text: sample),
                ],
              ),
              key: const Key('reading-sample'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'John 3:16 (KJV). Applies to every Bible passage on this device.',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// One dot per text size, the selected one filled.
class _SizeDots extends StatelessWidget {
  const _SizeDots({required this.selected});

  final double selected;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final scale in kReadingTextScales)
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scale == selected
                    ? context.colors.sage
                    : context.colors.line,
              ),
            ),
        ],
      ),
    );
  }
}
