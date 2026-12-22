import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/authentication/interfaces.dart';
import '../../domain/authentication/rules.dart';
import '../../domain/authentication/value_objects.dart';
import 'email_sign_in_cubit.dart' show EmailSignInStep;
import 'form_messages.dart';
import 'form_status.dart';

class ChangeEmailState extends Equatable {
  const ChangeEmailState({
    this.step = EmailSignInStep.email,
    this.email = '',
    this.emailError = '',
    this.code = '',
    this.status = FormStatus.idle,
    this.errorMessage = '',
    this.codeSentAt,
  });

  final EmailSignInStep step;

  /// The new email.
  final String email;
  final String emailError;
  final String code;

  /// [FormStatus.success] once the email has changed.
  final FormStatus status;
  final String errorMessage;
  final DateTime? codeSentAt;

  bool get isSubmitting => status == FormStatus.submitting;

  bool get canSubmitEmail => email.isNotEmpty && emailError.isEmpty;

  bool get canSubmitCode =>
      code.replaceAll(RegExp(r'\s'), '').length == kSignInCodeLength;

  DateTime? get resendAvailableAt => codeSentAt?.add(kResendCodeDelay);

  ChangeEmailState copyWith({
    EmailSignInStep? step,
    String? email,
    String? emailError,
    String? code,
    FormStatus? status,
    String? errorMessage,
    DateTime? codeSentAt,
  }) {
    return ChangeEmailState(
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

/// Change email: the new address, then the code emailed to it.
class ChangeEmailCubit extends Cubit<ChangeEmailState> {
  ChangeEmailCubit(this._facade, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(const ChangeEmailState());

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

  Future<void> resendCode() async {
    final at = state.resendAvailableAt;
    if (state.isSubmitting || (at != null && _clock().isBefore(at))) return;
    await _sendCode();
  }

  Future<bool> _sendCode() async {
    emit(state.copyWith(status: FormStatus.submitting, errorMessage: ''));
    try {
      await _facade.sendEmailChangeCode(EmailAddress(state.email));
      _safeEmit(state.copyWith(status: FormStatus.idle, codeSentAt: _clock()));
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
      await _facade.confirmEmailChange(
        newEmail: EmailAddress(state.email),
        code: SignInCode(state.code),
      );
      _safeEmit(state.copyWith(status: FormStatus.success));
    } catch (e, stackTrace) {
      _safeEmit(state.copyWith(
        status: FormStatus.failure,
        code: '',
        errorMessage: authErrorMessage(e, stackTrace),
      ));
    }
  }

  /// Back to entering the new email.
  void useDifferentEmail() => emit(const ChangeEmailState());

  void _safeEmit(ChangeEmailState next) {
    if (!isClosed) emit(next);
  }
}
