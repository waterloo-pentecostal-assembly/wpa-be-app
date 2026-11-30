import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';

/// Shown while the authentication state is resolved; the router redirects.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.paper,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: context.colors.sageFill,
                borderRadius: BorderRadius.circular(20),
                boxShadow: context.colors.shadowRaised,
              ),
              child: Image.asset(
                AppAssets.logo,
                color: Colors.white,
                colorBlendMode: BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const LoadingState(),
          ],
        ),
      ),
    );
  }
}
