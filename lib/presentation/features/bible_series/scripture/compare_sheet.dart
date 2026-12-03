import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/bible/scripture_cubit.dart';
import '../../../../application/common/load_status.dart';
import '../../../../domain/bible/entities.dart';
import '../../../../domain/bible/exceptions.dart';
import '../../../design_system/components.dart';
import 'bible_version_picker.dart';

/// Shows the selected verses in the current version next to another
/// version, which the user can change.
Future<void> showCompareSheet(BuildContext context) {
  final cubit = context.read<ScriptureCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: const FractionallySizedBox(
        heightFactor: 0.75,
        child: CompareSheet(),
      ),
    ),
  ).whenComplete(cubit.closeComparison);
}

class CompareSheet extends StatefulWidget {
  const CompareSheet({super.key});

  @override
  State<CompareSheet> createState() => _CompareSheetState();
}

class _CompareSheetState extends State<CompareSheet> {
  /// The selection being compared, captured when the sheet opens.
  late final ScriptureState _opened = context.read<ScriptureCubit>().state;
  late final String _reference = _opened.selectionReference;
  late final List<VerseText> _current = _opened.selectionVerses;

  @override
  void initState() {
    super.initState();
    _startDefault();
  }

  /// Compares with the default version once versions are known.
  void _startDefault() {
    final cubit = context.read<ScriptureCubit>();
    if (cubit.state.comparison != null) return;
    final id = cubit.state.defaultCompareBibleId;
    if (id != null) cubit.compare(id);
  }

  void _pickVersion() {
    final cubit = context.read<ScriptureCubit>();
    showBibleVersionPicker(
      context,
      source: cubit,
      versionsOf: (s) => (status: s.versionsStatus, versions: s.versions),
      onRetry: cubit.retryVersions,
      selectedId: cubit.state.comparison?.bibleId,
      excludeId: cubit.state.bibleId,
      onSelected: (id) {
        if (id != null) cubit.compare(id);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScriptureCubit, ScriptureState>(
      listenWhen: (a, b) => a.versionsStatus != b.versionsStatus,
      listener: (_, __) => _startDefault(),
      builder: (context, state) {
        final comparison = state.comparison;
        return ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          children: [
            const Eyebrow('Compare versions'),
            const SizedBox(height: 4),
            Text('Compare $_reference', style: context.text.headlineSmall),
            const SizedBox(height: AppSpacing.lg),
            _VersionCard(
              header: _VersionHeader(
                abbreviation: state.abbreviationOf(state.bibleId),
                name: state.versionOf(state.bibleId)?.name ?? '',
              ),
              child: _Verses(_current),
            ),
            const SizedBox(height: AppSpacing.md),
            _VersionCard(
              tinted: true,
              header: _VersionHeader(
                abbreviation: comparison == null
                    ? 'Choose a version'
                    : state.abbreviationOf(comparison.bibleId),
                name: state.versionOf(comparison?.bibleId)?.name ?? '',
                onTap: state.versionsStatus.isSuccess ? _pickVersion : null,
              ),
              child: _comparison(context, state),
            ),
          ],
        );
      },
    );
  }

  Widget _comparison(BuildContext context, ScriptureState state) {
    final comparison = state.comparison;
    if (state.versionsStatus.isFailure && comparison == null) {
      return _Retry(
        message: 'Unable to load Bible versions',
        onRetry: context.read<ScriptureCubit>().retryVersions,
      );
    }
    if (comparison == null &&
        state.versionsStatus.isSuccess &&
        state.defaultCompareBibleId == null) {
      return Text(
        'No other versions are available',
        style: context.textStyles.muted,
      );
    }
    if (comparison == null || comparison.status.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: LoadingState(),
      );
    }
    if (comparison.notFound) {
      return const ErrorState(kPassageNotFoundMessage, centered: false);
    }
    if (comparison.status.isFailure) {
      return _Retry(
        message: 'Unable to load this version',
        onRetry: () =>
            context.read<ScriptureCubit>().compare(comparison.bibleId),
      );
    }
    return _Verses(comparison.verses);
  }
}

/// A version's verses in a rounded card (the comparison one is tinted).
class _VersionCard extends StatelessWidget {
  const _VersionCard({
    required this.header,
    required this.child,
    this.tinted = false,
  });

  final Widget header;
  final Widget child;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: tinted ? context.colors.sagePale : context.colors.surface,
      borderColor: tinted ? context.colors.sageSoft : context.colors.line,
      shadow: !tinted,
      radius: AppRadii.xl,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [header, const SizedBox(height: AppSpacing.sm), child],
      ),
    );
  }
}

class _VersionHeader extends StatelessWidget {
  const _VersionHeader({
    required this.abbreviation,
    required this.name,
    this.onTap,
  });

  final String abbreviation;
  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          abbreviation,
          style: context.text.labelLarge?.copyWith(color: context.colors.sage),
        ),
        if (onTap != null)
          Icon(Icons.arrow_drop_down, color: context.colors.sage, size: 20),
      ],
    );
    return Row(
      children: [
        if (onTap == null)
          label
        else
          Material(
            color: context.colors.surface,
            shape: StadiumBorder(
              side: BorderSide(color: context.colors.sageLine),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 5, 4, 5),
                child: label,
              ),
            ),
          ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            name,
            style: context.text.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _Verses extends StatelessWidget {
  const _Verses(this.verses);

  final List<VerseText> verses;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: context.textStyles.reading.copyWith(fontSize: 17),
        children: [
          for (final v in verses) ...[
            TextSpan(
              text: '${v.number} ',
              style: context.textStyles.verseNumber,
            ),
            if (v.text.isEmpty)
              TextSpan(
                text: '(not in this version) ',
                style: context.textStyles.muted,
              )
            else
              TextSpan(text: '${v.text} '),
          ],
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorState(message, centered: false, onRetry: onRetry);
  }
}
