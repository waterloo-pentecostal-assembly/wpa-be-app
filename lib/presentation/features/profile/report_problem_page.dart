import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/authentication/form_status.dart';
import '../../../application/bug_reports/bug_report_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/bug_reports/entities.dart';
import '../../../domain/bug_reports/rules.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/formatting/dates.dart';

const _categories = {
  BugReportCategory.notWorking: 'Something isn’t working',
  BugReportCategory.looksWrong: 'Something looks wrong',
  BugReportCategory.crash: 'The app crashed or froze',
  BugReportCategory.other: 'Something else',
};

/// Titles of the diagnostics sections, in the order shown (any others
/// follow).
const _sectionTitles = {
  'app': 'App',
  'device': 'Device',
  'display': 'Screen',
  'accessibility': 'Accessibility',
  'locale': 'Language & time',
  'notifications': 'Notifications',
  'account': 'Account',
  'session': 'Recent activity',
};

/// How close to the limit the description's counter appears.
const _counterWithin = 200;

const kBugReportSentMessage = 'Thanks! Your report was sent.';
const kBugReportQueuedMessage =
    'You’re offline. Your report will be sent when you’re back online.';

/// Profile → Report a Problem. Expects a [BugReportCubit].
///
/// One column: what kind of problem (chips), what happened (text), Send
/// report, then a card listing everything sent with it (collapsed to a
/// one-line summary). Once sent, a toast thanks the user and the page
/// closes; if sending fails, a toast says so and the text stays.
class ReportProblemPage extends StatelessWidget {
  const ReportProblemPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<BugReportCubit, BugReportState>(
      listenWhen: (a, b) =>
          (a.status != b.status && b.status == FormStatus.success) ||
          (a.errorId != b.errorId && b.errorMessage != null),
      listener: (context, state) {
        if (state.status == FormStatus.success) {
          AppToast.info(
            context,
            state.queued ? kBugReportQueuedMessage : kBugReportSentMessage,
          );
          Navigator.maybePop(context);
        } else {
          AppToast.error(context, state.errorMessage!);
        }
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const AppHeader(
                title: 'Report a Problem',
                eyebrow: 'Help us improve',
              ),
              Expanded(
                child: BlocBuilder<BugReportCubit, BugReportState>(
                  builder: (context, state) => PageScrollView(
                    safeTop: false,
                    maxWidth: kReadingMaxWidth,
                    children: [_Form(state: state)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.state});

  final BugReportState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BugReportCubit>();
    final busy = state.isSubmitting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Tell us what went wrong and we’ll look into it. We may email you '
          'if we need more details.',
          style: context.textStyles.muted,
        ),
        const LabeledDivider('What kind of problem?'),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: category, value: label)
                in _categories.entries)
              ChoiceChip(
                label: Text(label),
                // Resolved here: the theme's state-dependent chip label
                // style is not applied to ChoiceChip labels.
                labelStyle: context.text.labelMedium?.copyWith(
                  color: category == state.category
                      ? Colors.white
                      : context.colors.inkSoft,
                ),
                selected: category == state.category,
                onSelected:
                    busy ? null : (_) => cubit.categoryChanged(category),
              ),
          ],
        ),
        const LabeledDivider('What happened?'),
        TextField(
          key: const Key('bug-report-description'),
          enabled: !busy,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          minLines: 6,
          maxLines: 14,
          maxLength: kMaxBugReportDescription,
          buildCounter: nearLimitCounter(within: _counterWithin),
          onChanged: cubit.descriptionChanged,
          style: context.textStyles.input,
          decoration: const InputDecoration(
            hintText: 'Describe the problem, and what you were doing when it '
                'happened.',
          ),
        ),
        if (state.descriptionError.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            state.descriptionError,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.error,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Send report',
          icon: Icons.send_rounded,
          busy: busy,
          onPressed: state.canSubmit ? cubit.submit : null,
        ),
        const SizedBox(height: AppSpacing.xl),
        _SentWithReport(state: state),
      ],
    );
  }
}

/// "Sent with your report": the diagnostics summary; tap to list every
/// field.
class _SentWithReport extends StatefulWidget {
  const _SentWithReport({required this.state});

  final BugReportState state;

  @override
  State<_SentWithReport> createState() => _SentWithReportState();
}

class _SentWithReportState extends State<_SentWithReport> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final loading = state.diagnosticsStatus.isLoading;
    final diagnostics = state.diagnostics;
    final summary = loading
        ? 'Gathering details…'
        : diagnostics.summary.isEmpty
            ? 'Details about the app and your device'
            : diagnostics.summary;
    final sections = [
      for (final name in _sectionTitles.keys)
        if (diagnostics.sections[name] case final fields?) (name, fields),
      for (final MapEntry(key: name, value: fields)
          in diagnostics.sections.entries)
        if (!_sectionTitles.containsKey(name)) (name, fields),
    ];
    final canExpand = !loading && sections.isNotEmpty;
    return AppCard(
      shadow: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: canExpand,
            expanded: canExpand ? _expanded : null,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.xl),
              onTap: canExpand
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const IconTile(icon: Icons.phone_iphone_rounded, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sent with your report',
                            style: context.text.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(summary, style: context.text.bodySmall),
                        ],
                      ),
                    ),
                    if (canExpand) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        _expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: context.colors.inkSoft,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (_expanded && canExpand) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (name, fields) in sections)
                    _DetailsSection(
                      title: _sectionTitles[name] ?? _label(name),
                      fields: fields,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A diagnostics section: its title, then a row per field.
class _DetailsSection extends StatelessWidget {
  const _DetailsSection({required this.title, required this.fields});

  final String title;
  final Map<String, Object?> fields;

  @override
  Widget build(BuildContext context) {
    final labelStyle = context.text.bodySmall?.copyWith(
      color: context.colors.inkFaint,
    );
    final valueStyle =
        context.text.bodySmall?.copyWith(color: context.colors.ink);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Eyebrow(title),
          const SizedBox(height: 6),
          for (final MapEntry(:key, :value) in fields.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(_label(key), style: labelStyle),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: Text(
                      _format(value),
                      maxLines: value is List ? null : 4,
                      overflow: value is List ? null : TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Words written in capitals (or mixed case) in labels.
const _acronyms = {
  'os': 'OS',
  'id': 'ID',
  'ios': 'iOS',
  'mb': 'MB',
  'ram': 'RAM',
  'sdk': 'SDK',
  'abis': 'ABIs',
  'utc': 'UTC',
};

/// `os_version` → "OS version", `app_memory_mb` → "App memory MB".
String _label(String key) {
  final text = key.split('_').map((w) => _acronyms[w] ?? w).join(' ');
  return text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';
}

String _format(Object? value) => switch (value) {
      null => '—',
      true => 'Yes',
      false => 'No',
      final DateTime d => DateFormats.timestamp(d),
      final double d =>
        d == d.roundToDouble() ? d.toStringAsFixed(1) : d.toStringAsFixed(2),
      final List<Object?> list when list.isEmpty => 'None',
      final List<Object?> list when list.every((e) => e is Map) =>
        list.map((e) => _formatEntry(e! as Map)).join('\n'),
      final List<Object?> list => list.map(_format).join(', '),
      final Map<Object?, Object?> map => _formatEntry(map),
      _ => '$value',
    };

/// A recent screen or error: its time, then where / what.
String _formatEntry(Map<Object?, Object?> entry) {
  final at = entry['at'];
  final text = entry['location'] ??
      entry['message'] ??
      entry.values.whereType<String>().firstOrNull ??
      '';
  return [if (at is DateTime) DateFormats.timeOfDay(at), '$text'].join('  ');
}
