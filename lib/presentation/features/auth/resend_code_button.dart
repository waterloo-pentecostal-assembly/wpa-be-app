import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';

/// Under a code field: "Resend code" (counting down until it's allowed),
/// "Use a different email" and a spam-folder hint.
class CodeStepFooter extends StatelessWidget {
  const CodeStepFooter({
    super.key,
    required this.resendAvailableAt,
    required this.onResend,
    required this.onUseDifferentEmail,
  });

  final DateTime? resendAvailableAt;
  final VoidCallback? onResend;
  final VoidCallback onUseDifferentEmail;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            ResendCodeButton(
              availableAt: resendAvailableAt,
              onPressed: onResend,
            ),
            TextButton(
              key: const Key('different-email'),
              onPressed: onUseDifferentEmail,
              child: const Text('Use a different email'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          "Can't find it? Check your spam or junk folder.",
          textAlign: TextAlign.center,
          style: context.textStyles.muted,
        ),
      ],
    );
  }
}

/// "Resend code", disabled with a countdown until [availableAt].
class ResendCodeButton extends StatefulWidget {
  const ResendCodeButton({
    super.key,
    required this.availableAt,
    required this.onPressed,
  });

  final DateTime? availableAt;
  final VoidCallback? onPressed;

  @override
  State<ResendCodeButton> createState() => _ResendCodeButtonState();
}

class _ResendCodeButtonState extends State<ResendCodeButton> {
  Timer? _timer;

  int get _secondsLeft {
    final at = widget.availableAt;
    if (at == null) return 0;
    final left = at.difference(DateTime.now()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  @override
  void initState() {
    super.initState();
    _tick();
  }

  @override
  void didUpdateWidget(ResendCodeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.availableAt != widget.availableAt) _tick();
  }

  void _tick() {
    _timer?.cancel();
    if (_secondsLeft > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {});
        if (_secondsLeft == 0) timer.cancel();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _secondsLeft;
    return TextButton(
      key: const Key('resend-code'),
      onPressed: left > 0 ? null : widget.onPressed,
      child: Text(left > 0 ? 'Resend code in ${left}s' : 'Resend code'),
    );
  }
}
