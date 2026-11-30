import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/bug_reports/entities.dart';
import '../../domain/bug_reports/interfaces.dart';
import '../../domain/bug_reports/validators.dart';
import '../../domain/common/exceptions.dart';
import '../authentication/form_status.dart';
import '../common/load_status.dart';

/// Shown when sending fails for an unrecognised reason.
const kBugReportSendError = 'Unable to send your report. Please try again.';

class BugReportState extends Equatable {
  const BugReportState({
    this.category = BugReportCategory.notWorking,
    this.description = '',
    this.descriptionError = '',
    this.diagnostics = Diagnostics.empty,
    this.diagnosticsStatus = LoadStatus.initial,
    this.status = FormStatus.idle,
    this.queued = false,
    this.errorMessage,
    this.errorId = 0,
  });

  final BugReportCategory category;

  /// The description, trimmed.
  final String description;

  /// Validation message ('' when valid).
  final String descriptionError;

  /// What is sent with the report (shown on the form).
  final Diagnostics diagnostics;
  final LoadStatus diagnosticsStatus;
  final FormStatus status;

  /// Sent, but the server had not confirmed it within
  /// [BugReportCubit.sendTimeout] (offline): Firestore keeps it and sends it
  /// once back online.
  final bool queued;

  /// Why sending failed; shown once per [errorId].
  final String? errorMessage;
  final int errorId;

  bool get isValid => description.isNotEmpty && descriptionError.isEmpty;

  bool get isSubmitting => status == FormStatus.submitting;

  /// Ready to send, and not sending or sent already.
  bool get canSubmit =>
      isValid && !isSubmitting && status != FormStatus.success;

  BugReportState copyWith({
    BugReportCategory? category,
    String? description,
    String? descriptionError,
    Diagnostics? diagnostics,
    LoadStatus? diagnosticsStatus,
    FormStatus? status,
    bool? queued,
    String? errorMessage,
    int? errorId,
  }) {
    return BugReportState(
      category: category ?? this.category,
      description: description ?? this.description,
      descriptionError: descriptionError ?? this.descriptionError,
      diagnostics: diagnostics ?? this.diagnostics,
      diagnosticsStatus: diagnosticsStatus ?? this.diagnosticsStatus,
      status: status ?? this.status,
      queued: queued ?? this.queued,
      errorMessage: errorMessage ?? this.errorMessage,
      errorId: errorId ?? this.errorId,
    );
  }

  @override
  List<Object?> get props => [
        category,
        description,
        descriptionError,
        diagnostics,
        diagnosticsStatus,
        status,
        queued,
        errorMessage,
        errorId,
      ];
}

/// Profile → Report a Problem: a category and a description, sent with
/// [Diagnostics] about the app and device (collected when the form opens,
/// and shown on it).
class BugReportCubit extends Cubit<BugReportState> {
  BugReportCubit({
    required IBugReportRepository repository,
    required IDiagnosticsCollector diagnostics,
    this.sendTimeout = const Duration(seconds: 15),
  })  : _repository = repository,
        _diagnostics = diagnostics,
        super(const BugReportState());

  final IBugReportRepository _repository;
  final IDiagnosticsCollector _diagnostics;

  /// How long to wait for the server before treating the report as
  /// [BugReportState.queued].
  final Duration sendTimeout;

  Future<Diagnostics>? _collecting;

  /// Collects the diagnostics.
  Future<void> load() async {
    emit(state.copyWith(diagnosticsStatus: LoadStatus.loading));
    final diagnostics = await _collect();
    if (!isClosed) {
      emit(state.copyWith(
        diagnostics: diagnostics,
        diagnosticsStatus: LoadStatus.success,
      ));
    }
  }

  /// Collected once; a report sent before collection finishes waits for it.
  Future<Diagnostics> _collect() => _collecting ??= () async {
        try {
          return await _diagnostics.collect();
        } catch (e, stackTrace) {
          reportError(e, stackTrace);
          return Diagnostics.empty;
        }
      }();

  void categoryChanged(BugReportCategory category) =>
      emit(state.copyWith(category: category));

  void descriptionChanged(String value) {
    try {
      emit(state.copyWith(
        description: validateBugReportDescription(value),
        descriptionError: '',
      ));
    } on ValueObjectException catch (e) {
      emit(state.copyWith(
          description: value.trim(), descriptionError: e.message));
    }
  }

  /// Sends the report. On failure the form keeps what was written and
  /// shows [BugReportState.errorMessage].
  Future<void> submit() async {
    if (!state.canSubmit) return;
    emit(state.copyWith(status: FormStatus.submitting));
    final report = BugReport(
      category: state.category,
      description: state.description,
    );
    try {
      final sending = _repository.submit(report, await _collect());
      var queued = false;
      await sending.timeout(sendTimeout, onTimeout: () {
        queued = true;
        // Still sending: record it if the server refuses it later.
        sending.then<void>((_) {}, onError: reportError);
      });
      if (!isClosed) {
        emit(state.copyWith(status: FormStatus.success, queued: queued));
      }
    } catch (e, stackTrace) {
      if (!isClosed) {
        emit(state.copyWith(
          status: FormStatus.failure,
          errorMessage: userMessageFor(
            e,
            stackTrace: stackTrace,
            fallback: kBugReportSendError,
          ),
          errorId: state.errorId + 1,
        ));
      }
    }
  }
}
