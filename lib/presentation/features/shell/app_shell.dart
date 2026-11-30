import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/notifications/notifications_cubit.dart';
import '../../design_system/components.dart';
import '../../foundation/layout/adaptive_shell.dart';
import '../../foundation/navigation/app_navigator.dart';
import '../audio/mini_player.dart';
import 'in_app_notification_banner.dart';

/// Main tab shell: Home, Community, Profile and Admin (admins). Bottom bar on
/// phones, a rail with the WPA mark on tablets. Giving is a card on the home
/// page, not a destination.
///
/// [child] is the router's branch navigator; [currentBranch] / [onSelectBranch]
/// use branch indices (0 = Engage, 1 = Community, 2 = Profile, 3 = Admin),
/// which are also the destination indices.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.currentBranch,
    required this.onSelectBranch,
    required this.isAdmin,
  });

  static const engageBranch = 0;
  static const communityBranch = 1;
  static const profileBranch = 2;
  static const adminBranch = 3;

  final Widget child;
  final int currentBranch;

  /// Called with the branch index and whether it is already selected
  /// (re-tapping returns to the branch root).
  final void Function(int branch, bool reselected) onSelectBranch;
  final bool isAdmin;

  static const _home = AdaptiveDestination(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: 'Home',
  );
  static const _community = AdaptiveDestination(
    icon: Icons.people_outline_rounded,
    selectedIcon: Icons.people_rounded,
    label: 'Community',
  );
  static const _profile = AdaptiveDestination(
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    label: 'Profile',
  );
  static const _admin = AdaptiveDestination(
    icon: Icons.shield_outlined,
    selectedIcon: Icons.shield_rounded,
    label: 'Admin',
  );

  /// Destination indices match branch indices; the admin branch falls back to
  /// Home when the user is not (or no longer) an admin.
  int get _selectedDestination => switch (currentBranch) {
        communityBranch || profileBranch => currentBranch,
        adminBranch => isAdmin ? adminBranch : engageBranch,
        _ => engageBranch,
      };

  void _onDestination(int branch) =>
      onSelectBranch(branch, branch == currentBranch);

  @override
  Widget build(BuildContext context) {
    // Read above the shell's Scaffold, which hides the keyboard inset from
    // its body.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return BlocListener<NotificationsCubit, NotificationsState>(
      listenWhen: (a, b) => b.latest != null && a.id != b.id,
      listener: (context, state) {
        final n = state.latest!;
        showNotificationBanner(
          context,
          title: n.title,
          body: n.body,
          onView: () => context.navigator.openNotification(n.data),
        );
      },
      // The app never exits with the back button; nested navigators pop first.
      child: PopScope(
        canPop: false,
        child: AdaptiveShell(
          destinations: [
            _home,
            _community,
            _profile,
            if (isAdmin) _admin,
          ],
          selectedIndex: _selectedDestination,
          onDestinationSelected: _onDestination,
          barDivider: true,
          railLeading: (context, extended) => _BrandMark(extended: extended),
          // The mini player stays visible on every tab while audio plays
          // (hidden while typing, to leave room above the keyboard).
          body: Column(
            children: [
              Expanded(child: child),
              if (!keyboardOpen) const MiniPlayer(),
            ],
          ),
        ),
      ),
    );
  }
}

/// WPA mark at the top of the navigation rail.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    final tile = IconTile(
      icon: Icons.menu_book_rounded,
      size: 48,
      color: Colors.white,
      background: context.colors.sageFill,
      iconSize: 24,
    );
    return Semantics(
      label: 'WPA Bible Engagement',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 28),
        child: extended
            ? SizedBox(
                width: 200,
                child: Row(
                  children: [
                    tile,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WPA',
                            style: context.text.headlineSmall?.copyWith(
                                color: context.colors.sage, height: 1),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'BIBLE ENGAGEMENT',
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: context.textStyles.eyebrow
                                .copyWith(fontSize: 9, letterSpacing: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : tile,
      ),
    );
  }
}
