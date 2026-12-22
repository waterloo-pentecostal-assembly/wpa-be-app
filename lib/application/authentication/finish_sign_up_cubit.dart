import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/authentication/interfaces.dart';
import '../../domain/authentication/value_objects.dart';
import 'form_messages.dart';
import 'form_status.dart';

class FinishSignUpState extends Equatable {
  const FinishSignUpState({
    this.firstName = '',
    this.firstNameError = '',
    this.lastName = '',
    this.lastNameError = '',
    this.status = FormStatus.idle,
    this.errorMessage = '',
  });

  final String firstName;
  final String firstNameError;
  final String lastName;
  final String lastNameError;
  final FormStatus status;
  final String errorMessage;

  bool get isSubmitting => status == FormStatus.submitting;

  bool get isValid =>
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      firstNameError.isEmpty &&
      lastNameError.isEmpty;

  FinishSignUpState copyWith({
    String? firstName,
    String? firstNameError,
    String? lastName,
    String? lastNameError,
    FormStatus? status,
    String? errorMessage,
  }) {
    return FinishSignUpState(
      firstName: firstName ?? this.firstName,
      firstNameError: firstNameError ?? this.firstNameError,
      lastName: lastName ?? this.lastName,
      lastNameError: lastNameError ?? this.lastNameError,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        firstName,
        firstNameError,
        lastName,
        lastNameError,
        status,
        errorMessage,
      ];
}

/// "What's your name?" for a new account: creates the profile, which puts
/// the account in the approval queue.
class FinishSignUpCubit extends Cubit<FinishSignUpState> {
  FinishSignUpCubit(this._facade) : super(const FinishSignUpState());

  final IAuthenticationFacade _facade;

  void firstNameChanged(String value) => emit(state.copyWith(
        firstName: value,
        firstNameError: validationError(() => Name(value)),
      ));

  void lastNameChanged(String value) => emit(state.copyWith(
        lastName: value,
        lastNameError: validationError(() => Name(value)),
      ));

  Future<void> submit() async {
    if (!state.isValid || state.isSubmitting) return;
    emit(state.copyWith(status: FormStatus.submitting, errorMessage: ''));
    try {
      await _facade.completeProfile(
        firstName: Name(state.firstName),
        lastName: Name(state.lastName),
      );
      if (!isClosed) emit(state.copyWith(status: FormStatus.success));
    } catch (e, stackTrace) {
      if (!isClosed) {
        emit(state.copyWith(
          status: FormStatus.failure,
          errorMessage: authErrorMessage(e, stackTrace),
        ));
      }
    }
  }
}
