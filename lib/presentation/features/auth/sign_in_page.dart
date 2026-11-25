import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/authentication/sign_in_cubit.dart';
import '../../design_system/components.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'auth_layout.dart';

/// Expects a [SignInCubit] above it. On success the router redirects to the
/// main shell (the authentication state changes).
class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SignInCubit, SignInState>(
      builder: (context, state) {
        if (state.isSubmitting) return const Scaffold(body: LoadingState());
        final cubit = context.read<SignInCubit>();
        return AuthLayout(
          logoHeight: 200,
          title: 'Welcome back.',
          subtitle: 'Sign in to continue your daily reading, community and '
              'personal journey.',
          errorMessage: state.errorMessage,
          fields: [
            AuthTextField(
              hint: 'Email Address',
              initialValue: state.emailAddress,
              error: state.emailAddressError,
              onChanged: cubit.emailChanged,
              keyboardType: TextInputType.emailAddress,
              placeholder: 'you@example.com',
              autofillHints: const [AutofillHints.email],
            ),
            AuthTextField(
              hint: 'Password',
              initialValue: state.password,
              error: state.passwordError,
              onChanged: cubit.passwordChanged,
              obscure: true,
              placeholder: 'Your password',
              autofillHints: const [AutofillHints.password],
            ),
          ],
          beforeButton: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: context.navigator.openPasswordReset,
                child: Text(
                  'Forgot Password?',
                  style: context.textStyles.muted,
                ),
              ),
            ),
          ),
          buttonLabel: 'LOGIN',
          onSubmit: state.isValid ? cubit.submit : null,
          footer: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text("Don't have an account?", style: context.textStyles.muted),
              LinkButton(
                label: 'Sign Up',
                icon: null,
                onPressed: context.navigator.openSignUp,
              ),
            ],
          ),
        );
      },
    );
  }
}
