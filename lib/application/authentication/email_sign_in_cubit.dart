import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/authentication/entities.dart';
import '../../domain/authentication/interfaces.dart';
import '../../domain/authentication/rules.dart';
import '../../domain/authentication/value_objects.dart';
import '../../domain/common/exceptions.dart';
import 'form_messages.dart';
import 'form_status.dart';

enum EmailSignInStep { email, code }

class EmailSignInState extends Equatable {
  const EmailSignInState({
    this.step = EmailSignInStep.email,
    this.email = '',
    this.emailError = '',
    this.code = '',
    this.status = FormStatus.idle,
    this.errorMessage = '',
    this.codeSentAt,
  });

  final EmailSignInStep step;
  final String email;
  final String emailError;
  final String code;
  final FormStatus status;

  /// Error shown above the form ('' when none).
  final String errorMessage;

  /// When the last code was sent (for "Resend code").
  final DateTime? codeSentAt;

  bool get isSubmitting => status == FormStatus.submitting;

  bool get canSubmitEmail => email.isNotEmpty && emailError.isEmpty;

  bool get canSubmitCode =>
      code.replaceAll(RegExp(r'\s'), '').length == kSignInCodeLength;

  /// When "Resend code" becomes available.
  DateTime? get resendAvailableAt => codeSentAt?.add(kResendCodeDelay);

  EmailSignInState copyWith({
    EmailSignInStep? step,
    String? email,
    String? emailError,
    String? code,
    FormStatus? status,
    String? errorMessage,
    DateTime? codeSentAt,
  }) {
    return EmailSignInState(
      step: step ?? this.step,
      email: email ?? this.email,
      emailError: emailError ?? this.emailError,
      code: code ?? this.code,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      codeSentAt: codeSentAt ?? this.codeSentAt,
    );
  }

  @override
  List<Object?> get props =>
      [step, email, emailError, code, status, errorMessage, codeSentAt];
}

/// "Continue with email": the email, then the emailed code. A correct code
/// signs in (the app then shows the app, the waiting screen or "What's
/// your name?", following the authentication state).
class EmailSignInCubit extends Cubit<EmailSignInState> {
  EmailSignInCubit(this._facade, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(const EmailSignInState());

  final IAuthenticationFacade _facade;
  final DateTime Function() _clock;

  void emailChanged(String value) => emit(state.copyWith(
        email: value.trim(),
        emailError: validationError(() => EmailAddress(value)),
        errorMessage: '',
      ));

  void codeChanged(String value) =>
      emit(state.copyWith(code: value, errorMessage: ''));

  Future<void> submitEmail() async {
    if (!state.canSubmitEmail || state.isSubmitting) return;
    if (await _sendCode()) {
      _safeEmit(state.copyWith(step: EmailSignInStep.code, code: ''));
    }
  }

  /// Sends another code (after [kResendCodeDelay]).
  Future<void> resendCode() async {
    final at = state.resendAvailableAt;
    if (state.isSubmitting || (at != null && _clock().isBefore(at))) return;
    await _sendCode();
  }

  Future<bool> _sendCode() async {
    emit(state.copyWith(status: FormStatus.submitting, errorMessage: ''));
    try {
      await _facade.sendSignInCode(EmailAddress(state.email));
      _safeEmit(state.copyWith(
        status: FormStatus.idle,
        codeSentAt: _clock(),
      ));
      return true;
    } catch (e, stackTrace) {
      _safeEmit(state.copyWith(
        status: FormStatus.failure,
        errorMessage: authErrorMessage(e, stackTrace),
      ));
      return false;
    }
  }

  Future<void> submitCode() async {
    if (!state.canSubmitCode || state.isSubmitting) return;
    emit(state.copyWith(status: FormStatus.submitting, errorMessage: ''));
    try {
      final status = await _facade.verifySignInCode(
        email: EmailAddress(state.email),
        code: SignInCode(state.code),
      );
      unawaited(_registerDevice(status));
      _safeEmit(state.copyWith(status: FormStatus.success));
    } catch (e, stackTrace) {
      _safeEmit(state.copyWith(
        status: FormStatus.failure,
        code: '',
        errorMessage: authErrorMessage(e, stackTrace),
      ));
    }
  }

  /// Back to the email step.
  void useDifferentEmail() => emit(const EmailSignInState());

  /// Saves this device's push token, approved or not (the approval
  /// notification goes to it). Best-effort.
  Future<void> _registerDevice(AccountStatus status) async {
    final userId = switch (status) {
      Approved(:final user) => user.id,
      AwaitingApproval(:final account) => account.id,
      ProfileMissing(:final id) => id,
      SignedOut() => null,
    };
    if (userId == null) return;
    try {
      if (!await _facade.deviceTokenExists(userId)) {
        await _facade.addDeviceToken(userId);
      }
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
    }
  }

  void _safeEmit(EmailSignInState next) {
    if (!isClosed) emit(next);
  }
}
