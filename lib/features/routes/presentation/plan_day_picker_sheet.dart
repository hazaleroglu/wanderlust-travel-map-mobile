import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

/// Asks which trip plan day to use, with the option to create a dated day.
/// Returns null when the sheet is dismissed.
Future<TripPlanDay?> showPlanDayPicker(
  BuildContext context, {
  required List<TripPlanDay> days,
  required AppContent content,
  String? title,
  String? subtitle,
}) =>
    showModalBottomSheet<TripPlanDay>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PlanDayPickerSheet(
        days: days,
        content: content,
        title: title,
        subtitle: subtitle,
      ),
    );

class _PlanDayPickerSheet extends ConsumerStatefulWidget {
  const _PlanDayPickerSheet({
    required this.days,
    required this.content,
    this.title,
    this.subtitle,
  });

  final List<TripPlanDay> days;
  final AppContent content;
  final String? title;
  final String? subtitle;

  @override
  ConsumerState<_PlanDayPickerSheet> createState() =>
      _PlanDayPickerSheetState();
}

class _PlanDayPickerSheetState extends ConsumerState<_PlanDayPickerSheet> {
  var _creating = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.title ?? widget.content.text('routes.choosePlanDay'),
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: 5),
            Text(
              widget.subtitle ??
                  widget.content.text('routes.choosePlanDaySubtitle'),
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .48,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.days.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final day = widget.days[index];
                  final date = day.plannedDate == null
                      ? widget.content.text('routes.myPlan.dateNotSet')
                      : MaterialLocalizations.of(context)
                          .formatMediumDate(day.plannedDate!);
                  return AppCard(
                    onTap: () => Navigator.pop(context, day),
                    color: colors.surfaceContainerHighest,
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor:
                              AppColors.cyan.withValues(alpha: .16),
                          foregroundColor: AppColors.cyan,
                          child: Text(
                            '${index + 1}',
                            style: AppTypography.label,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                day.displayName(widget.content),
                                style: AppTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                date,
                                style: AppTypography.supporting.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _creating ? null : _createDay,
                icon: _creating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_rounded),
                label: Text(widget.content.text('routes.myPlan.addDay')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createDay() async {
    final latestDate = widget.days
        .map((day) => day.plannedDate)
        .whereType<DateTime>()
        .fold<DateTime?>(
          null,
          (latest, date) =>
              latest == null || date.isAfter(latest) ? date : latest,
        );
    final initialDate =
        latestDate?.add(const Duration(days: 1)) ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: widget.content.text('routes.myPlan.selectDate'),
    );
    if (selected == null || !mounted) return;

    setState(() => _creating = true);
    try {
      final day = await ref.read(tripPlanProvider.notifier).addDay(selected);
      if (mounted) Navigator.pop(context, day);
    } catch (error) {
      if (!mounted) return;
      setState(() => _creating = false);
      showAppNotice(
        context,
        localizedError(error, widget.content),
        tone: AppNoticeTone.error,
      );
    }
  }
}
