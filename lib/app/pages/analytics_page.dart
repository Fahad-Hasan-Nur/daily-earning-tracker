import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'date_report_page.dart';
import 'monthly_report_page.dart';
import 'yearly_report_page.dart';

enum ReportPeriod { daily, monthly, yearly }

/// The Analytics tab: the daily, monthly and yearly reports behind a switch.
class AnalyticsPage extends StatelessWidget {
  final ReportPeriod period;
  final ValueChanged<ReportPeriod> onPeriodChanged;
  final VoidCallback onOpenProfile;

  const AnalyticsPage({
    super.key,
    required this.period,
    required this.onPeriodChanged,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppHeader(title: 'Analytics', onProfile: onOpenProfile),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: SegmentedTabs<ReportPeriod>(
            items: const [
              (ReportPeriod.daily, 'Daily'),
              (ReportPeriod.monthly, 'Monthly'),
              (ReportPeriod.yearly, 'Yearly'),
            ],
            selected: period,
            onChanged: onPeriodChanged,
            background: AppColors.surfaceLow,
            selectedColor: AppColors.surfaceHigh,
            selectedTextColor: AppColors.primary,
          ),
        ),
        Expanded(
          child: switch (period) {
            ReportPeriod.daily => const DateReportPage(embedded: true),
            ReportPeriod.monthly => const MonthlyReportPage(embedded: true),
            ReportPeriod.yearly => const YearlyReportPage(embedded: true),
          },
        ),
      ],
    );
  }
}
