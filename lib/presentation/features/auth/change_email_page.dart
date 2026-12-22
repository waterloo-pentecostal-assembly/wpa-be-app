import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/authentication/authentication_cubit.dart';
import '../../../application/authentication/change_email_cubit.dart';
import '../../../application/authentication/email_sign_in_cubit.dart'
    show EmailSignInStep;
import '../../../application/authentication/form_status.dart';
import '../../foundation/feedback/toast.dart';
import 'auth_layout.dart';
import 'resend_code_button.dart';

/// Change email: the new address, then the code sent to it. Expects a
/// [ChangeEmailCubit] above it. Closes once the email has changed.
class ChangeEmailPage extends StatelessWidget {
  const ChangeEmailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final current =
        context.select((AuthenticationCubit c) => c.state.signedInEmail);
    return BlocConsumer<ChangeEmailCubit, ChangeEmailState>(
      listenWhen: (a, b) =>
          a.status != b.status && b.status == FormStatus.success,
      listener: (context, state) {
        AppToast.info(context, 'Your email is now ${state.email}');
        Navigator.maybePop(context);
      },
      builder: (context, state) {
        final cubit = context.read<ChangeEmailCubit>();
        return switch (state.step) {
          EmailSignInStep.email => AuthLayout(
              logoHeight: 100,
              showBack: true,
              title: 'Change your email',
              subtitle: current == null
                  ? "We'll send a code to your new email to confirm it."
                  : 'You sign in with $current. We\'ll send a code to your '
                      'new email to confirm it.',
              errorMessage: state.errorMessage,
              fields: [
                AuthTextField(
                  key: const Key('new-email-field'),
                  hint: 'New email address',
                  initialValue: state.email,
                  error: state.emailError,
                  onChanged: cubit.emailChanged,
                  keyboardType: TextInputType.emailAddress,
                  placeholder: 'you@example.com',
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => cubit.submitEmail(),
                  autofocus: true,
                ),
              ],
              buttonLabel: 'Send code',
              busy: state.isSubmitting,
              onSubmit: state.canSubmitEmail ? cubit.submitEmail : null,
            ),
          EmailSignInStep.code => AuthLayout(
              logoHeight: 100,
              showBack: true,
              title: 'Check your new email',
              subtitle: 'Enter the 6-digit code we sent to ${state.email}.',
              errorMessage: state.errorMessage,
              fields: [
                AuthCodeField(
                  code: state.code,
                  onChanged: cubit.codeChanged,
                  onCompleted: cubit.submitCode,
                ),
              ],
              buttonLabel: 'Confirm',
              busy: state.isSubmitting,
              onSubmit: state.canSubmitCode ? cubit.submitCode : null,
              footer: CodeStepFooter(
                resendAvailableAt: state.resendAvailableAt,
                onResend: state.isSubmitting ? null : cubit.resendCode,
                onUseDifferentEmail: cubit.useDifferentEmail,
              ),
            ),
        };
      },
    );
  }
}
