import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/authentication/change_email_cubit.dart';
import 'package:wpa_app/application/authentication/email_sign_in_cubit.dart';
import 'package:wpa_app/application/authentication/finish_sign_up_cubit.dart';
import 'package:wpa_app/application/authentication/form_messages.dart';
import 'package:wpa_app/application/authentication/form_status.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/exceptions.dart';
import 'package:wpa_app/domain/common/exceptions.dart';

import '../../helpers/fakes.dart';

const _wrongCode = AuthenticationException(
  code: AuthenticationExceptionCode.codeIncorrect,
  message: "That code isn't right.",
  details: 3,
);

void main() {
  late FakeAuthenticationFacade facade;
  late DateTime now;

  setUp(() {
    facade = FakeAuthenticationFacade(user: buildUser(id: 'u-9'));
    now = DateTime(2026, 12, 21, 10);
  });

  group('validationError', () {
    test('returns empty string when valid', () {
      expect(validationError(() {}), '');
    });
    test('returns the value object message', () {
      expect(
        validationError(() => throw const ValueObjectException(message: 'x')),
        'x',
      );
    });
    test('falls back to the unknown error message', () {
      expect(validationError(() => throw StateError('boom')),
          kUnknownErrorMessage);
    });
  });

  group('authErrorMessage', () {
    test('a wrong code says how many tries are left', () {
      expect(authErrorMessage(_wrongCode, StackTrace.empty),
          "That code isn't right. 3 tries left.");
      expect(
        authErrorMessage(
          const AuthenticationException(
            code: AuthenticationExceptionCode.codeIncorrect,
            message: "That code isn't right.",
            details: 1,
          ),
          StackTrace.empty,
        ),
        "That code isn't right. 1 try left.",
      );
    });
    test('other expected errors use the server message', () {
      expect(
        authErrorMessage(
          const AuthenticationException(
            code: AuthenticationExceptionCode.tooManyCodes,
            message: 'Too many codes requested. Try again later.',
          ),
          StackTrace.empty,
        ),
        'Too many codes requested. Try again later.',
      );
    });
    test('anything else is the unknown error message', () {
      expect(authErrorMessage(StateError('boom'), StackTrace.empty),
          kUnknownErrorMessage);
    });
  });

  group('EmailSignInCubit', () {
    EmailSignInCubit build() => EmailSignInCubit(facade, clock: () => now);

    test('validates the email', () {
      final cubit = build()..emailChanged('nope');
      expect(cubit.state.emailError, 'Enter a valid email address.');
      expect(cubit.state.canSubmitEmail, isFalse);
      cubit.emailChanged(' jane@example.com ');
      expect(cubit.state.email, 'jane@example.com');
      expect(cubit.state.emailError, '');
      expect(cubit.state.canSubmitEmail, isTrue);
    });

    test('sends a code and moves to the code step', () async {
      final cubit = build()..emailChanged('jane@example.com');
      await cubit.submitEmail();
      expect(facade.calls, ['sendSignInCode']);
      expect(facade.lastEmail?.value, 'jane@example.com');
      expect(cubit.state.step, EmailSignInStep.code);
      expect(cubit.state.codeSentAt, now);
      expect(
          cubit.state.resendAvailableAt, now.add(const Duration(seconds: 60)));
    });

    test('stays on the email step when the code cannot be sent', () async {
      facade.sendCodeError = const AuthenticationException(
        code: AuthenticationExceptionCode.emailNotSent,
        message: "We couldn't send the email.",
      );
      final cubit = build()..emailChanged('jane@example.com');
      await cubit.submitEmail();
      expect(cubit.state.step, EmailSignInStep.email);
      expect(cubit.state.status, FormStatus.failure);
      expect(cubit.state.errorMessage, "We couldn't send the email.");
    });

    test('signs in with the code and registers the device', () async {
      facade.deviceTokenExistsResult = false;
      final cubit = build()..emailChanged('jane@example.com');
      await cubit.submitEmail();
      cubit.codeChanged('123456');
      expect(cubit.state.canSubmitCode, isTrue);
      await cubit.submitCode();
      expect(facade.lastCode?.value, '123456');
      expect(cubit.state.status, FormStatus.success);
      await Future<void>.delayed(Duration.zero);
      expect(facade.lastDeviceTokenUserId, 'u-9');
    });

    test('registers the device of a new account too', () async {
      facade
        ..deviceTokenExistsResult = false
        ..status = const ProfileMissing(id: 'new-1', email: 'jane@example.com');
      final cubit = build()
        ..emailChanged('jane@example.com')
        ..codeChanged('123456');
      await cubit.submitCode();
      await Future<void>.delayed(Duration.zero);
      expect(facade.lastDeviceTokenUserId, 'new-1');
    });

    test('a wrong code clears the field and says so', () async {
      facade.verifyError = _wrongCode;
      final cubit = build()
        ..emailChanged('jane@example.com')
        ..codeChanged('123456');
      await cubit.submitCode();
      expect(cubit.state.status, FormStatus.failure);
      expect(cubit.state.code, '');
      expect(cubit.state.errorMessage, "That code isn't right. 3 tries left.");
    });

    test('needs six digits before checking', () async {
      final cubit = build()
        ..emailChanged('jane@example.com')
        ..codeChanged('123');
      expect(cubit.state.canSubmitCode, isFalse);
      await cubit.submitCode();
      expect(facade.calls, isEmpty);
    });

    test('resends only after the delay', () async {
      final cubit = build()..emailChanged('jane@example.com');
      await cubit.submitEmail();
      await cubit.resendCode();
      expect(facade.callCount('sendSignInCode'), 1);
      now = now.add(const Duration(seconds: 60));
      await cubit.resendCode();
      expect(facade.callCount('sendSignInCode'), 2);
      expect(cubit.state.step, EmailSignInStep.code);
    });

    test('use a different email goes back to the start', () async {
      final cubit = build()..emailChanged('jane@example.com');
      await cubit.submitEmail();
      cubit.useDifferentEmail();
      expect(cubit.state, const EmailSignInState());
    });
  });

  group('FinishSignUpCubit', () {
    blocTest<FinishSignUpCubit, FinishSignUpState>(
      'needs both names',
      build: () => FinishSignUpCubit(facade),
      act: (c) => c
        ..firstNameChanged(' ')
        ..lastNameChanged('Doe'),
      verify: (c) {
        expect(c.state.firstNameError, 'Enter your name.');
        expect(c.state.isValid, isFalse);
      },
    );

    test('creates the profile with trimmed names', () async {
      final cubit = FinishSignUpCubit(facade)
        ..firstNameChanged(' Jane ')
        ..lastNameChanged('Doe');
      await cubit.submit();
      expect(facade.lastFirstName?.value, 'Jane');
      expect(facade.lastLastName?.value, 'Doe');
      expect(cubit.state.status, FormStatus.success);
    });

    test('shows an error when the profile cannot be saved', () async {
      facade.completeProfileError = StateError('offline');
      final cubit = FinishSignUpCubit(facade)
        ..firstNameChanged('Jane')
        ..lastNameChanged('Doe');
      await cubit.submit();
      expect(cubit.state.status, FormStatus.failure);
      expect(cubit.state.errorMessage, kUnknownErrorMessage);
    });
  });

  group('ChangeEmailCubit', () {
    ChangeEmailCubit build() => ChangeEmailCubit(facade, clock: () => now);

    test('sends a code to the new email, then confirms it', () async {
      final cubit = build()..emailChanged('new@example.com');
      await cubit.submitEmail();
      expect(facade.calls, ['sendEmailChangeCode']);
      expect(cubit.state.step, EmailSignInStep.code);
      cubit.codeChanged('654321');
      await cubit.submitCode();
      expect(facade.lastEmail?.value, 'new@example.com');
      expect(facade.lastCode?.value, '654321');
      expect(cubit.state.status, FormStatus.success);
    });

    test('says when the email is taken', () async {
      facade.sendCodeError = const AuthenticationException(
        code: AuthenticationExceptionCode.emailInUse,
        message: 'Another account uses this email.',
      );
      final cubit = build()..emailChanged('taken@example.com');
      await cubit.submitEmail();
      expect(cubit.state.step, EmailSignInStep.email);
      expect(cubit.state.errorMessage, 'Another account uses this email.');
    });

    test('a wrong code clears the field', () async {
      facade.verifyError = _wrongCode;
      final cubit = build()
        ..emailChanged('new@example.com')
        ..codeChanged('654321');
      await cubit.submitCode();
      expect(cubit.state.code, '');
      expect(cubit.state.status, FormStatus.failure);
    });
  });
}
