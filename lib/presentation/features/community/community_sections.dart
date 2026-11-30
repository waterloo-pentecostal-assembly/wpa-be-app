import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';
import '../../foundation/navigation/app_navigator.dart';

extension CommunitySectionUi on CommunitySection {
  String get label => switch (this) {
        CommunitySection.groups => 'Groups',
        CommunitySection.prayer => 'Prayer',
        CommunitySection.testimonies => 'Testimonies',
        CommunitySection.devotionals => 'Devotionals',
      };

  /// Sized and coloured by the [IconTheme].
  Widget get icon => switch (this) {
        CommunitySection.groups => const Icon(Icons.groups_outlined),
        CommunitySection.prayer => const PrayingHandsIcon(),
        CommunitySection.testimonies => const PraiseHandsIcon(),
        CommunitySection.devotionals => const Icon(Icons.auto_stories_outlined),
      };
}

/// The Community tab's section picker (design "community-switcher"): a card
/// of four options, two by two on phones and in one row from 560 wide, the
/// selected one filled sage.
class CommunitySectionSwitcher extends StatelessWidget {
  const CommunitySectionSwitcher({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final CommunitySection selected;
  final ValueChanged<CommunitySection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: context.colors.line),
        boxShadow: context.colors.shadowSoft,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const sections = CommunitySection.values;
          final perRow = constraints.maxWidth >= 560 ? sections.length : 2;
          return Column(
            children: [
              for (var start = 0; start < sections.length; start += perRow)
                Row(
                  children: [
                    for (final s in sections.skip(start).take(perRow))
                      Expanded(
                        child: _Option(
                          section: s,
                          selected: s == selected,
                          onTap: () {
                            if (s != selected) onSelected(s);
                          },
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.section,
    required this.selected,
    required this.onTap,
  });

  final CommunitySection section;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : context.colors.inkSoft;
    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: selected ? context.colors.sageFill : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: Row(
                children: [
                  IconTheme.merge(
                    data: IconThemeData(size: 20, color: fg),
                    child: section.icon,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      section.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelLarge?.copyWith(color: fg),
                    ),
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
