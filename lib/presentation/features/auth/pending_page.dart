import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/authentication/authentication_cubit.dart';
import '../../../application/authentication/finish_sign_up_cubit.dart';
import '../../../application/links/links_cubit.dart';
import '../../design_system/components.dart';
import '../../foundation/navigation/app_navigator.dart';
import '../../foundation/platform/external_links.dart';
import 'auth_layout.dart';

/// Signed in, not in the app yet. Follows the [AuthenticationCubit]:
/// - "What's your name?" for a new account (creates the profile);
/// - "Almost there" while a pastor approves it (the app opens by itself
///   once approved);
/// - "Your sign-up wasn't approved".
///
/// Expects a [FinishSignUpCubit] above it.
class PendingPage extends StatelessWidget {
  const PendingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthenticationCubit>().state;
    return switch (auth.status) {
      AuthStatus.needsProfile => _FinishSignUp(email: auth.email ?? ''),
      AuthStatus.awaitingApproval => _Waiting(auth),
      AuthStatus.notApproved => _NotApproved(email: auth.email ?? ''),
      _ => const Scaffold(body: LoadingState()),
    };
  }
}

class _FinishSignUp extends StatelessWidget {
  const _FinishSignUp({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinishSignUpCubit, FinishSignUpState>(
      builder: (context, state) {
        final cubit = context.read<FinishSignUpCubit>();
        return AuthLayout(
          logoHeight: 100,
          title: "What's your name?",
          subtitle: 'Welcome! This is how people at church will see you in '
              'the app.',
          errorMessage: state.errorMessage,
          fields: [
            AuthTextField(
              key: const Key('first-name-field'),
              hint: 'First name',
              initialValue: state.firstName,
              error: state.firstNameError,
              onChanged: cubit.firstNameChanged,
              autofillHints: const [AutofillHints.givenName],
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofocus: true,
            ),
            AuthTextField(
              key: const Key('last-name-field'),
              hint: 'Last name',
              initialValue: state.lastName,
              error: state.lastNameError,
              onChanged: cubit.lastNameChanged,
              autofillHints: const [AutofillHints.familyName],
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => cubit.submit(),
            ),
          ],
          buttonLabel: 'Continue',
          busy: state.isSubmitting,
          onSubmit: state.isValid ? cubit.submit : null,
          footer: _SignedInAs(email: email),
        );
      },
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting(this.auth);

  final AuthenticationState auth;

  @override
  Widget build(BuildContext context) {
    final pending = auth.pending;
    final name = pending?.firstName.trim() ?? '';
    return AuthLayout(
      logoHeight: 100,
      title: name.isEmpty ? 'Almost there.' : 'Almost there, $name.',
      subtitle: 'Thanks for signing up! Someone from the church team will '
          'approve your account, usually within a day or two.',
      errorMessage: '',
      fields: const [
        _Step(
          done: true,
          title: 'Account created',
        ),
        _Step(
          done: false,
          title: 'Waiting for approval',
          detail: "We'll send you a notification, and the app will open by "
              'itself.',
        ),
      ],
      buttonLabel: null,
      onSubmit: null,
      footer: _SignedInAs(email: pending?.email ?? '', canChange: true),
    );
  }
}

class _NotApproved extends StatelessWidget {
  const _NotApproved({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final helpEmail = context.select((LinksCubit c) => c.state.links.helpEmail);
    final hasHelp = helpEmail != null && helpEmail.isNotEmpty;
    return AuthLayout(
      logoHeight: 100,
      title: "Your sign-up wasn't approved",
      subtitle:
          'If you think this is a mistake, please contact the church office.',
      errorMessage: '',
      fields: const [],
      beforeButton: const SizedBox.shrink(),
      buttonLabel: hasHelp ? 'Contact the church office' : null,
      onSubmit: hasHelp
          ? () => openExternal(
                context,
                mailtoUri(helpEmail, 'My WPA app sign-up'),
              )
          : null,
      footer: _SignedInAs(email: email),
    );
  }
}

/// One line of the waiting checklist.
class _Step extends StatelessWidget {
  const _Step({required this.done, required this.title, this.detail});

  final bool done;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: done ? colors.sageFill : colors.sagePale,
            shape: BoxShape.circle,
          ),
          child: Icon(
            done ? Icons.check_rounded : Icons.hourglass_top_rounded,
            size: 16,
            color: done ? Colors.white : colors.sage,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(title, style: context.text.titleSmall),
              if (detail != null) ...[
                const SizedBox(height: 2),
                Text(detail!, style: context.textStyles.muted),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "Signed in as jane@example.com", with Change email (optional) and Sign
/// out.
class _SignedInAs extends StatelessWidget {
  const _SignedInAs({required this.email, this.canChange = false});

  final String email;
  final bool canChange;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.md),
        if (email.isNotEmpty)
          Text.rich(
            TextSpan(
              text: 'Signed in as ',
              children: [
                TextSpan(
                  text: email,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: context.textStyles.muted,
          ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            if (canChange)
              TextButton(
                key: const Key('change-email'),
                onPressed: context.navigator.openChangeEmail,
                child: const Text('Change email'),
              ),
            TextButton(
              key: const Key('sign-out'),
              onPressed: () => context.read<AuthenticationCubit>().signOut(),
              child: const Text('Sign out'),
            ),
          ],
        ),
      ],
    );
  }
}
