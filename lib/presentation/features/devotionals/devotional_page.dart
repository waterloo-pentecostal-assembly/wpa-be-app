import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/common/load_status.dart';
import '../../../application/devotionals/devotional_detail_cubit.dart';
import '../../../domain/devotionals/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/formatting/dates.dart';
import 'devotional_card.dart';

/// One devotional to read: the title in the header, the writer and date, the
/// reference, then the reflection. One reading column (max
/// [kReadingMaxWidth]) centred on every width. Expects a
/// [DevotionalDetailCubit] above it.
class DevotionalPage extends StatelessWidget {
  const DevotionalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DevotionalDetailCubit, DevotionalDetailState>(
      builder: (context, state) {
        final cubit = context.read<DevotionalDetailCubit>();
        final devotional = state.devotional;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppHeader(
                  title: devotional?.title ?? 'Devotional',
                  eyebrow: 'Community devotional',
                  small: true,
                  onBack: () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: switch (state.status) {
                    LoadStatus.success when devotional != null =>
                      _Reading(devotional: devotional),
                    LoadStatus.failure => ErrorState(
                        state.errorMessage ?? 'Unable to load this devotional',
                        onRetry: cubit.load,
                      ),
                    _ => const LoadingState(),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading({required this.devotional});

  final Devotional devotional;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return PageScrollView(
      maxWidth: kReadingMaxWidth,
      safeTop: false,
      padding: EdgeInsets.fromLTRB(gutter, AppSpacing.lg, gutter, 48),
      children: [
        DevotionalByline(
          author: devotional.author,
          avatarSize: 44,
          date: DateFormats.readableDate(devotional.publishedAt),
        ),
        if (devotional.reference.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Eyebrow(devotional.reference, color: context.colors.sage),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: SelectableText(
            devotional.body,
            style:
                context.textStyles.reading.copyWith(fontSize: 19, height: 1.6),
          ),
        ),
      ],
    );
  }
}
