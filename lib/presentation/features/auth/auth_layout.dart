import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';
import '../../foundation/layout/window_size.dart';

/// Width at which the auth screens show the brand panel beside the form.
const _wideBreakpoint = 900.0;

/// Shared layout of the sign-in, waiting and change-email screens: a rounded
/// card on paper (centred on tablets), with a sage brand panel beside it on
/// wide windows.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.logoHeight,
    required this.errorMessage,
    required this.fields,
    required this.buttonLabel,
    required this.onSubmit,
    this.busy = false,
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

  /// `null` shows no button.
  final String? buttonLabel;

  /// `null` disables the button.
  final VoidCallback? onSubmit;

  /// Shows the button's progress spinner (and disables it).
  final bool busy;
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
                    busy: busy,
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
    required this.busy,
    required this.footer,
  });

  final double markSize;
  final String title;
  final String? subtitle;
  final String errorMessage;
  final List<Widget> fields;
  final Widget beforeButton;
  final String? buttonLabel;
  final VoidCallback? onSubmit;
  final bool busy;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final label = buttonLabel;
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
          if (label != null) ...[
            beforeButton,
            PrimaryButton(
              key: const Key('auth-submit'),
              label: label,
              busy: busy,
              onPressed: busy ? null : onSubmit,
            ),
          ],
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

/// Labelled text field showing the cubit's validation error once the
/// person has left the field (not while they're still typing).
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.hint,
    required this.initialValue,
    required this.error,
    required this.onChanged,
    this.keyboardType,
    this.placeholder,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
  });

  /// The field's label ("Email address").
  final String hint;
  final String initialValue;
  final String error;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;

  /// Light example text inside the empty field.
  final String? placeholder;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization textCapitalization;
  final bool autofocus;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final _focus = FocusNode();
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && !_left) setState(() => _left = true);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showError = _left && widget.error.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.hint, style: context.text.labelMedium),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: widget.initialValue,
          focusNode: _focus,
          style: context.textStyles.input,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          autocorrect: false,
          autofocus: widget.autofocus,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          autofillHints: widget.autofillHints,
          decoration: InputDecoration(
            hintText: widget.placeholder,
            errorText: showError ? widget.error : null,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}

/// The 6-digit code field: digits only, one-time-code autofill, and
/// [onCompleted] once all six are in. Follows [code], so clearing it in the
/// cubit (after a wrong code) clears the field.
class AuthCodeField extends StatefulWidget {
  const AuthCodeField({
    super.key,
    required this.code,
    required this.onChanged,
    required this.onCompleted,
  });

  final String code;
  final ValueChanged<String> onChanged;
  final VoidCallback onCompleted;

  @override
  State<AuthCodeField> createState() => _AuthCodeFieldState();
}

class _AuthCodeFieldState extends State<AuthCodeField> {
  late final _controller = TextEditingController(text: widget.code);

  @override
  void didUpdateWidget(AuthCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.code != _controller.text) _controller.text = widget.code;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Code', style: context.text.labelMedium),
        const SizedBox(height: 6),
        TextField(
          key: const Key('code-field'),
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          textAlign: TextAlign.center,
          style: context.textStyles.input.copyWith(
            fontSize: 26,
            letterSpacing: 10,
            fontWeight: FontWeight.w600,
          ),
          decoration: const InputDecoration(hintText: '••••••'),
          onChanged: (value) {
            widget.onChanged(value);
            if (value.length == 6) widget.onCompleted();
          },
          onSubmitted: (_) => widget.onCompleted(),
        ),
      ],
    );
  }
}
