import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';
import '../../foundation/layout/window_size.dart';

/// Width at which the auth screens show the brand panel beside the form.
const _wideBreakpoint = 900.0;

/// Shared layout of the sign-in, sign-up and password reset screens: a
/// rounded form card on paper (centred on tablets), with a sage brand panel
/// beside it on wide windows.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.logoHeight,
    required this.errorMessage,
    required this.fields,
    required this.buttonLabel,
    required this.onSubmit,
    this.beforeButton = const SizedBox(height: AppSpacing.xl),
    this.footer,
    this.title = 'Welcome back.',
    this.subtitle,
    this.showBack = false,
  });

  /// Larger values show a larger brand mark (sign in uses the largest).
  final double logoHeight;
  final String errorMessage;
  final List<Widget> fields;
  final String buttonLabel;

  /// `null` disables the button.
  final VoidCallback? onSubmit;
  final Widget beforeButton;
  final Widget? footer;

  /// Serif heading of the card.
  final String title;
  final String? subtitle;

  /// Shows a back button (screens pushed over sign in).
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final canPop = showBack && Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: context.colors.paper,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= _wideBreakpoint;
            final gutter = context.pageGutter;
            final form = Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: gutter,
                  vertical: AppSpacing.xxl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _AuthCard(
                    markSize: logoHeight >= 150 ? 58 : 50,
                    title: title,
                    subtitle: subtitle,
                    errorMessage: errorMessage,
                    fields: fields,
                    beforeButton: beforeButton,
                    buttonLabel: buttonLabel,
                    onSubmit: onSubmit,
                    footer: footer,
                  ),
                ),
              ),
            );
            final body = wide
                ? Row(
                    children: [
                      const Expanded(
                        flex: 5,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            AppSpacing.xl,
                            0,
                            AppSpacing.xl,
                          ),
                          child: _BrandPanel(),
                        ),
                      ),
                      Expanded(flex: 6, child: form),
                    ],
                  )
                : form;
            if (!canPop) return body;
            return Stack(
              children: [
                body,
                Positioned(
                  top: AppSpacing.md,
                  left: wide ? AppSpacing.xl + AppSpacing.lg : gutter,
                  child: CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    variant: wide
                        ? CircleIconButtonVariant.glass
                        : CircleIconButtonVariant.outlined,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Limits auth content width on large screens.
class ContentConstraintBox extends StatelessWidget {
  const ContentConstraintBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: child,
        ),
      );
}

/// The WPA flame on a sage tile.
class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 52, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'WPA',
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.2),
        decoration: BoxDecoration(
          // On a hero card (dark in both themes) the badge keeps its light
          // colours.
          color: onDark ? AppPalette.light.amberPale : context.colors.sageFill,
          borderRadius: BorderRadius.circular(size * 0.32),
          boxShadow: onDark ? null : context.colors.shadowSoft,
        ),
        child: Image.asset(
          AppAssets.logo,
          color: onDark ? AppPalette.light.sageDark : Colors.white,
          colorBlendMode: BlendMode.srcIn,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.markSize,
    required this.title,
    required this.subtitle,
    required this.errorMessage,
    required this.fields,
    required this.beforeButton,
    required this.buttonLabel,
    required this.onSubmit,
    required this.footer,
  });

  final double markSize;
  final String title;
  final String? subtitle;
  final String errorMessage;
  final List<Widget> fields;
  final Widget beforeButton;
  final String buttonLabel;
  final VoidCallback? onSubmit;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final compact = context.windowSize.isCompact;
    return Container(
      padding: EdgeInsets.all(compact ? 22 : 32),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        border: Border.all(color: context.colors.line),
        boxShadow: context.colors.shadowRaised,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _BrandMark(size: markSize),
          ),
          const SizedBox(height: 20),
          const Eyebrow('WPA Bible Engagement'),
          const SizedBox(height: 6),
          Text(title, style: context.text.headlineLarge),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, style: context.textStyles.muted),
          ],
          const SizedBox(height: 20),
          if (errorMessage.isNotEmpty) ...[
            _ErrorBanner(errorMessage),
            const SizedBox(height: AppSpacing.lg),
          ],
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            fields[i],
          ],
          beforeButton,
          PrimaryButton(label: buttonLabel, onPressed: onSubmit),
          if (footer != null) ...[
            const SizedBox(height: 20),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.errorPale,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: context.colors.error,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: context.text.bodyMedium
                  ?.copyWith(color: context.colors.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sage panel beside the form on wide windows.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final display = context.text.displayLarge?.copyWith(
      color: Colors.white,
      fontSize: 56,
      height: 0.98,
    );
    return HeroCard(
      radius: 30,
      padding: const EdgeInsets.all(40),
      child: SizedBox.expand(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _BrandMark(size: 56, onDark: true),
            const Spacer(),
            Eyebrow('Daily Bible engagement', color: context.colors.onHeroSoft),
            const SizedBox(height: 14),
            Text('Read.\nReflect.\nRespond.', style: display),
            const SizedBox(height: 18),
            Text(
              'A quiet space to grow in faith, together.',
              style: context.text.bodyLarge?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Labelled text field showing the cubit's validation error.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.hint,
    required this.initialValue,
    required this.error,
    required this.onChanged,
    this.obscure = false,
    this.keyboardType,
    this.placeholder,
    this.autofillHints,
  });

  /// The field's label ("Email Address").
  final String hint;
  final String initialValue;
  final String error;
  final ValueChanged<String> onChanged;
  final bool obscure;
  final TextInputType? keyboardType;

  /// Light example text inside the empty field.
  final String? placeholder;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(hint, style: context.text.labelMedium),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: initialValue,
          style: context.textStyles.input,
          onChanged: onChanged,
          obscureText: obscure,
          autocorrect: false,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          decoration: InputDecoration(
            hintText: placeholder,
            errorText: error.isEmpty ? null : error,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}
