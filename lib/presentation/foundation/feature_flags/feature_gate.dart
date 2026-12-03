import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/feature_flags/feature_flags_cubit.dart';
import '../../../domain/feature_flags/features.dart';

export '../../../domain/feature_flags/features.dart' show Feature;

extension FeatureFlagsContext on BuildContext {
  /// Whether the signed-in user gets [feature]. Rebuilds the calling widget
  /// when that changes. Expects the app-scope `FeatureFlagsCubit` above.
  bool isFeatureEnabled(Feature feature) =>
      select<FeatureFlagsCubit, bool>((c) => c.state.isEnabled(feature));

  /// [isFeatureEnabled] without subscribing, for callbacks (e.g. refresh).
  bool isFeatureEnabledNow(Feature feature) =>
      read<FeatureFlagsCubit>().state.isEnabled(feature);
}

/// Shows [child] only to users who get [feature], [fallback] (nothing by
/// default) to the rest, and [loading] (if given, otherwise [fallback])
/// while the flags are first read.
///
/// Build anything the feature needs (cubits that read its data) inside
/// [child], so nothing loads for users who don't get it.
class FeatureGate extends StatelessWidget {
  const FeatureGate({
    super.key,
    required this.feature,
    required this.child,
    this.fallback = const SizedBox.shrink(),
    this.loading,
  });

  final Feature feature;
  final Widget child;
  final Widget fallback;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    final enabled = context.isFeatureEnabled(feature);
    final isLoaded =
        context.select<FeatureFlagsCubit, bool>((c) => c.state.isLoaded);
    if (enabled) return child;
    return isLoaded ? fallback : loading ?? fallback;
  }
}
