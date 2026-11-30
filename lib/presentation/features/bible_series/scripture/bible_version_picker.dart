import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/common/load_status.dart';
import '../../../../domain/bible/entities.dart';
import '../../../design_system/components.dart';

/// The available Bible versions and their load status, as held by a cubit.
typedef BibleVersionList = ({LoadStatus status, List<BibleVersion> versions});

/// Opens a searchable list of the available Bible versions, grouped by
/// language. The list comes from [source] (any cubit; [versionsOf] picks it
/// out of its state, and follows it while open) and [onRetry] reloads it
/// after a failure. [onSelected] gets the chosen version id, or `null` for
/// the "series version" row (shown when [showSeriesVersion]; its subtitle is
/// [seriesBibleId]'s name when known). [selectedId] is checked; [excludeId]
/// is left out.
Future<void> showBibleVersionPicker<S>(
  BuildContext context, {
  required StateStreamable<S> source,
  required BibleVersionList Function(S state) versionsOf,
  required VoidCallback onRetry,
  required String? selectedId,
  required ValueChanged<String?> onSelected,
  bool showSeriesVersion = false,
  String? seriesBibleId,
  String? excludeId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.85,
      child: BlocBuilder<StateStreamable<S>, S>(
        bloc: source,
        builder: (_, state) => BibleVersionPicker(
          list: versionsOf(state),
          onRetry: onRetry,
          selectedId: selectedId,
          showSeriesVersion: showSeriesVersion,
          seriesBibleId: seriesBibleId,
          excludeId: excludeId,
          onSelected: (id) {
            Navigator.of(sheetContext).pop();
            onSelected(id);
          },
        ),
      ),
    ),
  );
}

class BibleVersionPicker extends StatefulWidget {
  const BibleVersionPicker({
    super.key,
    required this.list,
    required this.onRetry,
    required this.selectedId,
    required this.onSelected,
    this.showSeriesVersion = false,
    this.seriesBibleId,
    this.excludeId,
  });

  final BibleVersionList list;
  final VoidCallback onRetry;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  final bool showSeriesVersion;
  final String? seriesBibleId;
  final String? excludeId;

  @override
  State<BibleVersionPicker> createState() => _BibleVersionPickerState();
}

class _BibleVersionPickerState extends State<BibleVersionPicker> {
  String _query = '';

  bool _matches(BibleVersion v) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return v.name.toLowerCase().contains(q) ||
        v.abbreviation.toLowerCase().contains(q) ||
        v.languageName.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    final versions = [
      for (final v in list.versions)
        if (v.id != widget.excludeId && _matches(v)) v,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Read in'),
              const SizedBox(height: 4),
              Text('Bible version', style: context.text.headlineSmall),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.sm),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search versions',
            ),
            onChanged: (q) => setState(() => _query = q),
          ),
        ),
        Expanded(child: _list(context, list, versions)),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    BibleVersionList list,
    List<BibleVersion> versions,
  ) {
    if (list.status.isFailure) {
      return ErrorState(
        'Unable to load Bible versions',
        onRetry: widget.onRetry,
      );
    }
    if (list.status.isLoading) return const LoadingState();

    final seriesVersion =
        list.versions.where((v) => v.id == widget.seriesBibleId).firstOrNull;
    final rows = <Widget>[
      if (widget.showSeriesVersion && _query.trim().isEmpty)
        _VersionTile(
          title: 'Series version',
          subtitle: seriesVersion?.name ?? '',
          abbreviation: seriesVersion?.abbreviation ?? '',
          isSelected: widget.selectedId == null,
          onTap: () => widget.onSelected(null),
        ),
    ];
    String? language;
    for (final v in versions) {
      if (v.languageName != language) {
        language = v.languageName;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xs),
          child: Eyebrow(
            language.isEmpty ? 'Other' : language,
            color: context.colors.inkSoft,
          ),
        ));
      }
      rows.add(_VersionTile(
        title: v.name,
        subtitle: v.description,
        abbreviation: v.abbreviation,
        isSelected: v.id == widget.selectedId,
        onTap: () => widget.onSelected(v.id),
      ));
    }
    if (versions.isEmpty) rows.add(const EmptyState('No versions found'));
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: rows,
    );
  }
}

class _VersionTile extends StatelessWidget {
  const _VersionTile({
    required this.title,
    required this.subtitle,
    required this.abbreviation,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String abbreviation;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle.isNotEmpty && subtitle != title;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Material(
        color: isSelected ? context.colors.sagePale : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.md),
          onTap: onTap,
          child: Semantics(
            selected: isSelected,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    constraints: const BoxConstraints(minWidth: 56),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? context.colors.sageFill
                          : context.colors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      border: Border.all(
                        color: isSelected
                            ? context.colors.sageFill
                            : context.colors.line,
                      ),
                    ),
                    child: Text(
                      abbreviation,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium?.copyWith(
                        color: isSelected ? Colors.white : context.colors.sage,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.text.titleSmall),
                        if (hasSubtitle) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.check_rounded,
                      color: context.colors.sage,
                      size: 20,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
