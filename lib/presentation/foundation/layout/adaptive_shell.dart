import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'window_size.dart';

class AdaptiveDestination {
  const AdaptiveDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

/// Navigation scaffold that adapts to the window size:
/// compact -> bottom [NavigationBar], medium -> [NavigationRail],
/// expanded+ -> extended rail, which the user can collapse to the medium rail
/// (and expand again) with an icon button at its foot. Styling comes from the
/// theme only.
class AdaptiveShell extends StatefulWidget {
  const AdaptiveShell({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.railLeading,
    this.barDivider = false,
  });

  final List<AdaptiveDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;

  /// Optional header above the rail destinations (e.g. a brand mark);
  /// receives whether the rail is extended.
  final Widget Function(BuildContext context, bool extended)? railLeading;

  /// Draws a hairline (theme divider colour) above the bottom bar.
  final bool barDivider;

  @override
  State<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends State<AdaptiveShell> {
  /// Whether the user collapsed the extended rail. Kept while the window
  /// changes size (e.g. rotating a tablet), for the life of the shell.
  bool _collapsed = false;

  /// Running while the rail animates closed: its labels stay beside the
  /// icons until then, as a rail with labels under its icons can't animate
  /// its width.
  Timer? _collapsing;

  void _toggleRail() {
    setState(() {
      _collapsed = !_collapsed;
      _collapsing?.cancel();
      _collapsing = _collapsed
          ? Timer(kThemeAnimationDuration, () {
              if (mounted) setState(() => _collapsing = null);
            })
          : null;
    });
  }

  @override
  void dispose() {
    _collapsing?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = context.windowSize;
    if (size.isCompact) {
      final bar = NavigationBar(
        selectedIndex: widget.selectedIndex,
        onDestinationSelected: widget.onDestinationSelected,
        destinations: [
          for (final d in widget.destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon ?? d.icon),
              label: d.label,
            ),
        ],
      );
      return Scaffold(
        body: widget.body,
        // Short destination labels stay on one line at large text sizes; the
        // body keeps the user's full text scale.
        bottomNavigationBar: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: widget.barDivider
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                  ),
                  child: bar,
                )
              : bar,
        ),
      );
    }
    final collapsible = size.isAtLeastExpanded;
    final extended = collapsible && !_collapsed;
    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: NavigationRail(
                extended: extended,
                leading: widget.railLeading?.call(context, extended),
                labelType: extended || _collapsing != null
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                selectedIndex: widget.selectedIndex,
                onDestinationSelected: widget.onDestinationSelected,
                trailing: collapsible
                    ? _RailToggle(extended: extended, onPressed: _toggleRail)
                    : null,
                trailingAtBottom: true,
                destinations: [
                  for (final d in widget.destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon ?? d.icon),
                      label: Text(d.label),
                    ),
                ],
              ),
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: widget.body),
        ],
      ),
    );
  }
}

/// `«` (tooltip `Collapse menu`) at the foot of the extended rail, `»`
/// (`Expand menu`) at the foot of the collapsed one: the icon in line with
/// the destinations' icons, following the rail's width as it animates.
class _RailToggle extends StatelessWidget {
  const _RailToggle({required this.extended, required this.onPressed});

  final bool extended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = NavigationRailTheme.of(context);
    final minWidth = theme.minWidth ?? 80;
    final extendedWidth = theme.minExtendedWidth ?? 256;
    final animation = NavigationRail.extendedAnimation(context);
    final label = extended ? 'Collapse menu' : 'Expand menu';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => SizedBox(
          width: lerpDouble(minWidth, extendedWidth, animation.value),
          child:
              Align(alignment: AlignmentDirectional.centerStart, child: child),
        ),
        child: SizedBox(
          width: minWidth,
          child: Center(
            child: IconButton(
              tooltip: label,
              onPressed: onPressed,
              color: theme.unselectedIconTheme?.color,
              iconSize: theme.unselectedIconTheme?.size,
              icon: Icon(
                extended
                    ? Icons.keyboard_double_arrow_left_rounded
                    : Icons.keyboard_double_arrow_right_rounded,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
