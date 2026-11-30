import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';

/// [TabBar] styled as the design's segmented pill control: a white rounded
/// track with the selected tab filled sage. Uses the ambient
/// [DefaultTabController] unless [controller] is given.
class PillTabBar extends StatelessWidget implements PreferredSizeWidget {
  const PillTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.isScrollable = true,
  });

  final List<String> tabs;
  final TabController? controller;
  final bool isScrollable;

  @override
  Size get preferredSize => const Size.fromHeight(54);

  @override
  Widget build(BuildContext context) {
    final style = context.text.labelLarge;
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: context.colors.line),
        boxShadow: context.colors.shadowSoft,
      ),
      child: TabBar(
        controller: controller,
        isScrollable: isScrollable,
        tabAlignment: isScrollable ? TabAlignment.start : TabAlignment.fill,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: context.colors.sageFill,
          borderRadius: BorderRadius.circular(AppRadii.sm + 1),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: context.colors.inkSoft,
        labelStyle: style,
        unselectedLabelStyle: style,
        labelPadding: const EdgeInsets.symmetric(horizontal: 14),
        splashBorderRadius: BorderRadius.circular(AppRadii.sm + 1),
        tabs: [for (final t in tabs) Tab(height: 40, text: t)],
      ),
    );
  }
}

/// One option of a [SegmentedTabs].
class SegmentOption<T> {
  const SegmentOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Segmented pill control for switching views or filters without a
/// [TabController] (community sections, sign in / create account).
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: context.colors.line),
        boxShadow: context.colors.shadowSoft,
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(child: _segment(context, o, o.value == selected)),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, SegmentOption<T> o, bool active) {
    final fg = active ? Colors.white : context.colors.inkSoft;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? context.colors.sageFill : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.sm + 1),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.sm + 1),
          onTap: () => onChanged(o.value),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (o.icon != null) ...[
                  Icon(o.icon, size: 17, color: fg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    o.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelMedium?.copyWith(color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
