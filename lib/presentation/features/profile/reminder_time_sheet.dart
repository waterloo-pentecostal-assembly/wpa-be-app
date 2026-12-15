import 'package:material_ui/material_ui.dart';

import '../../../domain/notification_settings/entities.dart';
import '../../design_system/components.dart';

/// "10:00 AM" (or "10:00" when the device uses 24-hour time).
String formatReminderTime(BuildContext context, ReminderTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: time.hour, minute: time.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// Bottom sheet to pick the daily reminder time (on the hour or half hour).
/// Resolves to the picked time, or null if dismissed.
Future<ReminderTime?> showReminderTimeSheet(
  BuildContext context, {
  required ReminderTime initial,
}) {
  return showModalBottomSheet<ReminderTime>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => ReminderTimeSheet(initial: initial),
  );
}

/// The content of [showReminderTimeSheet]: a wheel of the half-hour times
/// and a Save button.
class ReminderTimeSheet extends StatefulWidget {
  const ReminderTimeSheet({super.key, required this.initial});

  final ReminderTime initial;

  static const _itemExtent = 44.0;

  @override
  State<ReminderTimeSheet> createState() => _ReminderTimeSheetState();
}

class _ReminderTimeSheetState extends State<ReminderTimeSheet> {
  late ReminderTime _time = widget.initial;
  late final _controller =
      FixedExtentScrollController(initialItem: widget.initial.index);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const extent = ReminderTimeSheet._itemExtent;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Reminder time', style: context.text.titleMedium),
          const SizedBox(height: 4),
          Text(
            "We'll remind you at this time on days with an engagement, "
            "unless you've already done that day's.",
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: extent * 5,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Highlight behind the selected row.
                Container(
                  height: extent,
                  decoration: BoxDecoration(
                    color: context.colors.sagePale,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                ListWheelScrollView.useDelegate(
                  key: const Key('reminder-time-wheel'),
                  controller: _controller,
                  itemExtent: extent,
                  diameterRatio: 1.8,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) =>
                      setState(() => _time = ReminderTime.all[i]),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: ReminderTime.all.length,
                    builder: (context, i) {
                      final time = ReminderTime.all[i];
                      final selected = time == _time;
                      return Center(
                        child: Text(
                          formatReminderTime(context, time),
                          style: context.text.titleMedium?.copyWith(
                            color: selected
                                ? context.colors.ink
                                : context.colors.inkSoft,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Save',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(_time),
          ),
        ],
      ),
    );
  }
}
