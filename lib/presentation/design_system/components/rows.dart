import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';
import 'app_card.dart';
import 'app_header.dart';

/// Tappable list row from the design's menu lists: optional icon tile, title
/// (+ subtitle), trailing icon.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.chevron_right_rounded,
    this.leadingIcon,
    this.subtitle,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;

  /// Trailing icon.
  final IconData icon;
  final IconData? leadingIcon;
  final String? subtitle;

  /// Red label and icons (e.g. delete account).
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final fg = destructive ? context.colors.error : context.colors.ink;
    final lead = leadingIcon;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            if (lead != null) ...[
              IconTile(
                icon: lead,
                size: 40,
                color: destructive ? context.colors.error : context.colors.sage,
                background: destructive
                    ? context.colors.errorPale
                    : context.colors.sagePale,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: context.text.titleSmall?.copyWith(color: fg),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: context.text.bodySmall),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              icon,
              color:
                  destructive ? context.colors.error : context.colors.inkFaint,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

/// White rounded group of rows separated by hairlines (design "menu-list").
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Title (+ optional subtitle) with an adaptive switch.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: context.text.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Switch.adaptive(
            // The real value even when disabled (e.g. while a form saves).
            value: value,
            onChanged: enabled ? onChanged : null,
            activeTrackColor: context.colors.sage,
          ),
        ],
      ),
    );
  }
}

/// Section label for grouped rows ("BIBLE", "SETTINGS").
class LabeledDivider extends StatelessWidget {
  const LabeledDivider(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, AppSpacing.xl, 4, 10),
        child: Eyebrow(label),
      );
}
