import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/bible/scripture_cubit.dart';
import '../../../design_system/components.dart';
import '../../../foundation/feedback/toast.dart';
import 'compare_sheet.dart';
import 'verse_note_sheet.dart';

/// Actions on the selected verses (note, save, compare, copy), shown at the
/// bottom of the screen while verses are selected.
class VerseActionBar extends StatelessWidget {
  const VerseActionBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ScriptureCubit, ScriptureState>(
      buildWhen: (a, b) =>
          a.selectedVerseIds != b.selectedVerseIds ||
          a.savedVerses != b.savedVerses ||
          a.versions != b.versions,
      builder: (context, state) {
        final selection = state.selection;
        return AnimatedSize(
          duration: const Duration(milliseconds: 150),
          child: selection.isEmpty
              ? const SizedBox(width: double.infinity)
              : _Bar(state: state),
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.state});

  final ScriptureState state;

  /// Unsave also removes the notes of the saved verses; confirm first.
  Future<void> _toggleSave(BuildContext context) async {
    final cubit = context.read<ScriptureCubit>();
    if (state.isSelectionSaved) {
      final withNotes = [
        for (final v in state.selectionSavedVerses)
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
    await cubit.toggleSaveSelection();
  }

  void _copy(BuildContext context) {
    final cubit = context.read<ScriptureCubit>();
    final version = state.abbreviationOf(state.bibleId);
    final reference = version.isEmpty
        ? state.selectionReference
        : '${state.selectionReference} ($version)';
    Clipboard.setData(
        ClipboardData(text: '$reference\n${state.selectionText}'));
    AppToast.info(context, 'Copied $reference');
    cubit.clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ScriptureCubit>();
    final isSaved = state.isSelectionSaved;
    final gutter = context.pageGutter;
    return ColoredBox(
      color: context.colors.paper,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, AppSpacing.sm, gutter, 10),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kReadingMaxWidth),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  border: Border.all(color: context.colors.sageLine),
                  boxShadow: context.colors.shadowSoft,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Eyebrow(
                                state.selection.length == 1
                                    ? 'Verse selected'
                                    : 'Passage selected',
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.selectionReference,
                                style: context.text.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Clear selection',
                          onPressed: cubit.clearSelection,
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.colors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Row(
                        children: [
                          _Action(
                            icon: Icons.edit_note,
                            label: 'Note',
                            onTap: () => showNoteEditor(context),
                          ),
                          _Action(
                            icon: isSaved
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            label: isSaved ? 'Unsave' : 'Save',
                            highlighted: isSaved,
                            onTap: () => _toggleSave(context),
                          ),
                          _Action(
                            icon: Icons.compare_arrows,
                            label: 'Compare',
                            onTap: () => showCompareSheet(context),
                          ),
                          _Action(
                            icon: Icons.copy,
                            label: 'Copy',
                            onTap: () => _copy(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Filled sage (e.g. the selection is saved).
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final fg = highlighted ? Colors.white : context.colors.sage;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color:
              highlighted ? context.colors.sageFill : context.colors.sagePale,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: fg, size: 22),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: context.text.labelMedium?.copyWith(color: fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
