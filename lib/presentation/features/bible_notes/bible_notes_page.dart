import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bible/bible_notes_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/bible/entities.dart';
import '../../../domain/bible/exceptions.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/formatting/dates.dart';
import '../../foundation/navigation/app_navigator.dart';
import '../bible_series/scripture/bible_version_picker.dart';
import '../bible_series/scripture/note_editor_sheet.dart';

/// The user's saved verses (each with an optional note), newest first,
/// filterable. Tap one for its full text and actions. Expects a
/// [BibleNotesCubit] above it.
///
/// Phone: one card per row. Tablet: two columns of cards.
class BibleNotesPage extends StatelessWidget {
  const BibleNotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<BibleNotesCubit, BibleNotesState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, s) => s.messageIsError
          ? AppToast.error(context, s.message!)
          : AppToast.info(context, s.message!),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const AppHeader(
                title: 'Notes & Saved Verses',
                eyebrow: 'Your library',
              ),
              const _Filters(),
              Expanded(
                child: BlocBuilder<BibleNotesCubit, BibleNotesState>(
                  builder: (context, state) {
                    if (state.status.isFailure) {
                      return ErrorState(
                        state.errorMessage ?? '',
                        onRetry: context.read<BibleNotesCubit>().load,
                      );
                    }
                    if (state.status.isLoading) return const LoadingState();
                    return _List(state: state);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters();

  static const _labels = {
    BibleNotesFilter.all: 'All',
    BibleNotesFilter.withNotes: 'With notes',
  };

  @override
  Widget build(BuildContext context) {
    final selected = context.select((BibleNotesCubit c) => c.state.filter);
    final gutter = context.pageGutter;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(gutter, AppSpacing.lg, gutter, AppSpacing.sm),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kPageMaxWidth),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final MapEntry(key: filter, value: label)
                        in _labels.entries)
                      ChoiceChip(
                        label: Text(label),
                        // Resolved here: the theme's state-dependent chip label
                        // style is not applied to ChoiceChip labels.
                        labelStyle: context.text.labelMedium?.copyWith(
                          color: filter == selected
                              ? Colors.white
                              : context.colors.inkSoft,
                        ),
                        selected: filter == selected,
                        onSelected: (_) =>
                            context.read<BibleNotesCubit>().setFilter(filter),
                      ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: context.colors.inkFaint,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Your notes are private to your account.',
                        style: context.text.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _List extends StatefulWidget {
  const _List({required this.state});

  final BibleNotesState state;

  @override
  State<_List> createState() => _ListState();
}

class _ListState extends State<_List> {
  static const _scrollThreshold = 200.0;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final p = _scrollController.position;
      if (p.maxScrollExtent - p.pixels <= _scrollThreshold) {
        context.read<BibleNotesCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  static String _emptyMessage(BibleNotesFilter filter) => switch (filter) {
        BibleNotesFilter.all => 'No saved verses yet. '
            'Tap a verse while reading to save it or add a note.',
        BibleNotesFilter.withNotes => 'No notes yet',
      };

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final items = state.visibleItems;
    return PageScrollView(
      controller: _scrollController,
      safeTop: false,
      children: [
        if (items.isEmpty && state.isEndOfList)
          EmptyState(
            _emptyMessage(state.filter),
            icon: Icons.bookmark_border_rounded,
          ),
        if (items.isNotEmpty)
          AdaptiveWrapGrid(
            minItemWidth: 320,
            maxColumns: 2,
            children: [for (final a in items) SavedVerseTile(savedVerse: a)],
          ),
        if (state.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: LoadingState(),
          )
        else if (!state.isEndOfList)
          // Also reachable when a filter leaves too few rows to scroll.
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Center(
              child: OutlinedButton(
                onPressed: context.read<BibleNotesCubit>().loadMore,
                child: const Text('Load more'),
              ),
            ),
          ),
      ],
    );
  }
}

/// Where it was saved: `Hope in Hard Times · Day 3` ('' if unknown), or
/// `Featured on home` (a featured verse or pastor's encouragement).
String savedFrom(SavedVerse v) => switch (v.origin) {
      SeriesDayOrigin(:final seriesTitle, :final day) => [
          if (seriesTitle.isNotEmpty) seriesTitle,
          if (day != null) 'Day $day',
        ].join(' · '),
      FeaturedContentOrigin() => 'Featured on home',
    };

/// [savedFrom] in sage, or nothing when unknown.
class _SavedFrom extends StatelessWidget {
  const _SavedFrom(this.savedVerse);

  final SavedVerse savedVerse;

  @override
  Widget build(BuildContext context) {
    final text = savedFrom(savedVerse);
    if (text.isEmpty) return const SizedBox.shrink();
    return Text(
      text,
      style: context.text.labelMedium?.copyWith(color: context.colors.sage),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A saved verse: reference, where it was saved (series · day), date and its
/// note (if any). The verses' text is only loaded in the details
/// ([showSavedVerseDetails]).
class SavedVerseTile extends StatelessWidget {
  const SavedVerseTile({super.key, required this.savedVerse});

  final SavedVerse savedVerse;

  @override
  Widget build(BuildContext context) {
    final v = savedVerse;
    return AppCard(
      onTap: () => showSavedVerseDetails(context, v),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: Icons.bookmark_rounded, size: 38),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.reference, style: context.text.titleLarge),
                    const SizedBox(height: 2),
                    _SavedFrom(v),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                DateFormats.shortDate(v.createdAt),
                style: context.text.bodySmall,
              ),
            ],
          ),
          if (v.note case final note?) ...[
            const SizedBox(height: AppSpacing.md),
            _NoteBox(note, maxLines: 4),
          ],
        ],
      ),
    );
  }
}

class _NoteBox extends StatelessWidget {
  const _NoteBox(this.note, {this.maxLines, this.labelled = false});

  final String note;
  final int? maxLines;

  /// Shows a "Your note" label (details sheet).
  final bool labelled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.amberPale,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.edit_note_rounded,
              size: 18,
              color: context.colors.amberDeep,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (labelled) ...[
                  Eyebrow('Your note', color: context.colors.amberDeep),
                  const SizedBox(height: 4),
                ],
                Text(
                  note,
                  maxLines: maxLines,
                  overflow: maxLines == null ? null : TextOverflow.ellipsis,
                  style: context.text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A saved verse in a sheet: the verses (loaded from the Bible API in the
/// version they were saved in), its note, and Open reading, Add note / Edit
/// note and Remove. The sheet follows changes to the saved verse.
Future<void> showSavedVerseDetails(BuildContext context, SavedVerse v) {
  final cubit = context.read<BibleNotesCubit>()..loadText(v.id);
  final navigator = context.navigator;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _SavedVerseDetails(
        savedVerseId: v.id,
        // Back to where it was saved from.
        onOpenReading: (origin) => switch (origin) {
          SeriesDayOrigin(:final seriesId, :final contentId) =>
            navigator.openContent(seriesId: seriesId, contentId: contentId),
          FeaturedContentOrigin(:final featuredContentId) =>
            navigator.openFeaturedContent(featuredContentId),
        },
      ),
    ),
  );
}

class _SavedVerseDetails extends StatelessWidget {
  const _SavedVerseDetails({
    required this.savedVerseId,
    required this.onOpenReading,
  });

  final String savedVerseId;
  final void Function(SavedVerseOrigin origin) onOpenReading;

  void _editNote(BuildContext context, SavedVerse v) {
    final cubit = context.read<BibleNotesCubit>();
    showNoteEditorSheet(
      context,
      title: v.reference,
      quote: cubit.state.texts[v.id]?.text ?? '',
      initialNote: v.note ?? '',
      onSave: (note) => cubit.setNote(v.id, note),
      onDelete: v.hasNote ? () => cubit.setNote(v.id, null) : null,
    );
  }

  Future<void> _remove(BuildContext context, SavedVerse v) async {
    final cubit = context.read<BibleNotesCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove saved verse',
      message: v.hasNote
          ? 'Remove ${v.reference} from your saved verses? Your note will be '
              'deleted too.'
          : 'Remove ${v.reference} from your saved verses?',
      destructive: true,
    );
    if (!confirmed) return;
    if (await cubit.remove(v.id) && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = context.select((BibleNotesCubit c) =>
        c.state.items.where((x) => x.id == savedVerseId).firstOrNull);
    if (v == null) return const SizedBox.shrink();
    final gutter = context.pageGutter;
    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpacing.xl),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(icon: Icons.bookmark_rounded, size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.reference, style: context.text.headlineSmall),
                  const SizedBox(height: 2),
                  _SavedFrom(v),
                  Text(
                    'Saved ${DateFormats.shortDate(v.createdAt)}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _VersionButton(savedVerseId: v.id),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: context.colors.line),
          ),
          child: _SavedVerseText(savedVerseId: v.id),
        ),
        if (v.note case final note?) ...[
          const SizedBox(height: AppSpacing.md),
          _NoteBox(note, labelled: true),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onOpenReading(v.origin);
              },
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: const Text('Open reading'),
            ),
            OutlinedButton.icon(
              onPressed: () => _editNote(context, v),
              icon: Icon(
                v.hasNote ? Icons.edit_outlined : Icons.edit_note,
                size: 18,
              ),
              label: Text(v.hasNote ? 'Edit note' : 'Add note'),
            ),
            TextButton.icon(
              onPressed: () => _remove(context, v),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Remove'),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.error,
                minimumSize: const Size(0, 46),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The version the verses are shown in (e.g. `KJV ▾`); opens the version
/// picker. Choosing one changes the user's version everywhere.
class _VersionButton extends StatelessWidget {
  const _VersionButton({required this.savedVerseId});

  final String savedVerseId;

  void _pick(BuildContext context) {
    final cubit = context.read<BibleNotesCubit>();
    final state = cubit.state;
    showBibleVersionPicker(
      context,
      source: cubit,
      versionsOf: (s) => (status: s.versionsStatus, versions: s.versions),
      onRetry: cubit.retryVersions,
      selectedId: state.preferredBibleId,
      showSeriesVersion: true,
      // Without a preference the text is in its series' version.
      seriesBibleId: state.preferredBibleId == null
          ? state.texts[savedVerseId]?.bibleId
          : null,
      onSelected: cubit.selectBible,
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = context.select((BibleNotesCubit c) =>
        c.state.abbreviationOf(c.state.texts[savedVerseId]?.bibleId));
    return TextButton.icon(
      onPressed: () => _pick(context),
      style: TextButton.styleFrom(
        backgroundColor: context.colors.sagePale,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
      ),
      icon: const Icon(Icons.menu_book_outlined, size: 16),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label.isEmpty ? 'Version' : label),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    );
  }
}

/// The verses of a saved verse: loading, failed (+ Retry) or the text.
class _SavedVerseText extends StatelessWidget {
  const _SavedVerseText({required this.savedVerseId});

  final String savedVerseId;

  @override
  Widget build(BuildContext context) {
    final load =
        context.select((BibleNotesCubit c) => c.state.texts[savedVerseId]);
    if (load == null || load.status.isLoading) {
      return const LoadingState();
    }
    if (load.notFound) {
      return const ErrorState(kPassageNotFoundMessage, centered: false);
    }
    if (load.status.isFailure || load.text.isEmpty) {
      return ErrorState(
        'Unable to load scripture',
        centered: false,
        onRetry: () => context.read<BibleNotesCubit>().loadText(savedVerseId),
      );
    }
    return Text(load.text, style: context.textStyles.reading);
  }
}
