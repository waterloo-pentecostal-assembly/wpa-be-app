import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/authentication/email_sign_in_cubit.dart';
import '../../design_system/components.dart';
import 'auth_layout.dart';
import 'resend_code_button.dart';

/// "Continue with email": the email, then the emailed code. Expects an
/// [EmailSignInCubit] above it. A correct code changes the authentication
/// state and the router moves on (to the app, the waiting screen or "What's
/// your name?").
class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EmailSignInCubit, EmailSignInState>(
      builder: (context, state) => switch (state.step) {
        EmailSignInStep.email => _EmailStep(state),
        EmailSignInStep.code => _CodeStep(state),
      },
    );
  }
}

class _EmailStep extends StatelessWidget {
  const _EmailStep(this.state);

  final EmailSignInState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmailSignInCubit>();
    return AuthLayout(
      logoHeight: 200,
      title: 'Welcome.',
      subtitle: "Sign in or create your account with your email. We'll send "
          "you a code, so there's no password to remember.",
      errorMessage: state.errorMessage,
      fields: [
        AuthTextField(
          key: const Key('email-field'),
          hint: 'Email address',
          initialValue: state.email,
          error: state.emailError,
          onChanged: cubit.emailChanged,
          keyboardType: TextInputType.emailAddress,
          placeholder: 'you@example.com',
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => cubit.submitEmail(),
        ),
      ],
      buttonLabel: 'Continue',
      busy: state.isSubmitting,
      onSubmit: state.canSubmitEmail ? cubit.submitEmail : null,
      footer: Text(
        'New here? A pastor approves new accounts, usually within a day '
        'or two.',
        textAlign: TextAlign.center,
        style: context.textStyles.muted,
      ),
    );
  }
}

class _CodeStep extends StatelessWidget {
  const _CodeStep(this.state);

  final EmailSignInState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmailSignInCubit>();
    return AuthLayout(
      logoHeight: 100,
      title: 'Check your email',
      subtitle: 'Enter the 6-digit code we sent to ${state.email}.',
      errorMessage: state.errorMessage,
      fields: [
        AuthCodeField(
          code: state.code,
          onChanged: cubit.codeChanged,
          onCompleted: cubit.submitCode,
        ),
      ],
      buttonLabel: 'Continue',
      busy: state.isSubmitting,
      onSubmit: state.canSubmitCode ? cubit.submitCode : null,
      footer: CodeStepFooter(
        resendAvailableAt: state.resendAvailableAt,
        onResend: state.isSubmitting ? null : cubit.resendCode,
        onUseDifferentEmail: cubit.useDifferentEmail,
      ),
    );
  }
}
