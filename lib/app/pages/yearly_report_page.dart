import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/record_controller.dart';
import '../data/models/record_model.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/loan_widgets.dart';
import '../widgets/record_widgets.dart';
import '../widgets/ui.dart';
import 'monthly_report_page.dart';

class YearlyReportPage extends StatefulWidget {
  /// Shown inside the Analytics tab rather than opened on its own.
  final bool embedded;

  const YearlyReportPage({super.key, this.embedded = false});

  @override
  State<YearlyReportPage> createState() => _YearlyReportPageState();
}

class _YearlyReportPageState extends State<YearlyReportPage> {
  static const _firstYear = 2020;

  final record = Get.find<RecordController>();
  late int selectedYear = DateTime.now().year;

  // Kept rather than made in build, so redrawing the page doesn't fetch again.
  late Future<List<RecordModel>> _yearlyRecords = _load(selectedYear);

  /// The month picked on the chart, or null until one is.
  int? _chartMonth;

  Future<List<RecordModel>> _load(int year) => record.getRecordsByDateRange(
    DateTime(year, 1, 1),
    DateTime(year, 12, 31, 23, 59, 59),
  );

  void _changeYear(int year) {
    setState(() {
      selectedYear = year;
      _yearlyRecords = _load(year);
      _chartMonth = null;
    });
  }

  void _openMonth(int month) {
    Get.to(
      () => MonthlyReportPage(initialMonth: DateTime(selectedYear, month, 1)),
    );
  }

  Map<int, Map<String, double>> _getMonthlyDataForYear(
    List<RecordModel> records,
  ) {
    final monthlyData = <int, Map<String, double>>{};

    // Initialize all months with zero values
    for (int month = 1; month <= 12; month++) {
      monthlyData[month] = {
        'income': 0.0,
        'expense': 0.0,
        'investment': 0.0,
        'loan': 0.0,
        'loanRepaid': 0.0,
        'balance': 0.0,
      };
    }

    // Filter records for the selected year and aggregate by month
    for (var rec in records) {
      final month = rec.date.month;
      if (rec.type == 'income') {
        monthlyData[month]!['income'] =
            (monthlyData[month]!['income'] ?? 0.0) + rec.amount;
      } else if (rec.type == 'expense') {
        monthlyData[month]!['expense'] =
            (monthlyData[month]!['expense'] ?? 0.0) + rec.amount;
      } else if (rec.isLoan) {
        monthlyData[month]!['loan'] =
            (monthlyData[month]!['loan'] ?? 0.0) + rec.amount;
      } else if (rec.isLoanRepayment) {
        monthlyData[month]!['loanRepaid'] =
            (monthlyData[month]!['loanRepaid'] ?? 0.0) + rec.amount;
      } else {
        monthlyData[month]!['investment'] =
            (monthlyData[month]!['investment'] ?? 0.0) + rec.amount;
      }
      monthlyData[month]!['balance'] =
          (monthlyData[month]!['balance'] ?? 0.0) + rec.cashEffect;
    }

    return monthlyData;
  }

  /// How many records each month has, indexed by month number.
  List<int> _entriesPerMonth(List<RecordModel> records) {
    final counts = List.filled(13, 0);
    for (final rec in records) {
      counts[rec.date.month]++;
    }
    return counts;
  }

  String _monthName(int month, String pattern) =>
      DateFormat(pattern).format(DateTime(selectedYear, month));

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _pad(_buildYearSelector()),
          const SizedBox(height: 16),
          FutureBuilder<List<RecordModel>>(
            future: _yearlyRecords,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Could not load $selectedYear',
                  message: '${snapshot.error}',
                );
              }

              final yearlyRecords = snapshot.data ?? [];
              final monthlyData = _getMonthlyDataForYear(yearlyRecords);
              final entries = _entriesPerMonth(yearlyRecords);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _pad(_buildYearlySummaryCard(yearlyRecords, monthlyData)),
                  const SizedBox(height: 24),
                  _pad(_buildTrajectory(monthlyData, entries)),
                  _buildCategorySummary(yearlyRecords),
                  const SizedBox(height: 24),
                  _pad(_buildMonthlyList(monthlyData, entries)),
                ],
              );
            },
          ),
        ],
      ),
    );

    if (widget.embedded) return body;
    return PushedPage(title: 'Yearly Report', body: body);
  }

  Widget _pad(Widget child) => Padding(padding: pagePadding, child: child);

  Widget _buildYearSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _stepButton(
            Icons.chevron_left_rounded,
            'Previous year',
            selectedYear > _firstYear
                ? () => _changeYear(selectedYear - 1)
                : null,
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Year $selectedYear',
                  style: AppText.headlineSm(tabular: true),
                ),
              ],
            ),
          ),
          _stepButton(
            Icons.chevron_right_rounded,
            'Next year',
            selectedYear < DateTime.now().year
                ? () => _changeYear(selectedYear + 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _stepButton(IconData icon, String tooltip, VoidCallback? onPressed) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        disabledBackgroundColor: AppColors.surface.withValues(alpha: 0.4),
        disabledForegroundColor: AppColors.outlineVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Icon(icon),
    );
  }

  Widget _buildYearlySummaryCard(
    List<RecordModel> yearlyRecords,
    Map<int, Map<String, double>> monthlyData,
  ) {
    double totalIncome = 0;
    double totalExpense = 0;
    double totalInvestment = 0;
    double totalLoanGiven = 0;
    double totalLoanRepaid = 0;

    for (var month in monthlyData.values) {
      totalIncome += month['income'] ?? 0;
      totalExpense += month['expense'] ?? 0;
      totalInvestment += month['investment'] ?? 0;
      totalLoanGiven += month['loan'] ?? 0;
      totalLoanRepaid += month['loanRepaid'] ?? 0;
    }

    final balance = RecordModel.cashBalance(yearlyRecords);
    String entriesOf(String type) =>
        _entries(yearlyRecords.where((r) => r.type == type).length);

    return GlowCard(
      glow: AppColors.primary,
      secondGlow: AppColors.income,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Dot(color: AppColors.income),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'NET CASH POSITION ($selectedYear)',
                  style: AppText.labelMd(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BigAmount(balance),
          const SizedBox(height: 4),
          Text(
            'Investment balance: ${taka(totalInvestment)}',
            style: AppText.bodySm(),
          ),
          if (totalLoanGiven > 0 || totalLoanRepaid > 0) ...[
            const SizedBox(height: 12),
            _buildLoanTicker(totalLoanGiven, totalLoanRepaid),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatPillar(
                  icon: Icons.arrow_downward_rounded,
                  label: 'TOTAL IN',
                  value: taka(totalIncome, decimals: false, plus: true),
                  color: AppColors.income,
                  caption: entriesOf('income'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: StatPillar(
                  icon: Icons.arrow_upward_rounded,
                  label: 'TOTAL OUT',
                  value: taka(-totalExpense, decimals: false),
                  color: AppColors.expense,
                  caption: entriesOf('expense'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: StatPillar(
                  icon: Icons.savings_outlined,
                  label: 'INVESTED',
                  value: taka(totalInvestment, decimals: false),
                  color: AppColors.invest,
                  caption: entriesOf('investment'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoanTicker(double given, double repaid) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.handshake_outlined,
            size: 17,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(child: Text('Loans', style: AppText.bodySm())),
          Text(
            '${taka(given, decimals: false)} given',
            style: AppText.labelMd(tabular: true),
          ),
          if (repaid > 0) ...[
            const SizedBox(width: 6),
            Pill(
              '${taka(repaid, decimals: false)} repaid',
              color: AppColors.income,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrajectory(
    Map<int, Map<String, double>> monthlyData,
    List<int> entries,
  ) {
    final now = DateTime.now();
    final activeMonths = [
      for (var month = 1; month <= 12; month++)
        if (entries[month] > 0) month,
    ];
    final selected =
        _chartMonth ??
        (selectedYear == now.year
            ? now.month
            : activeMonths.isEmpty
            ? null
            : activeMonths.last);
    final maxValue = monthlyData.values.fold(0.0, (highest, data) {
      final income = data['income']!;
      final expense = data['expense']!;
      final larger = income > expense ? income : expense;
      return larger > highest ? larger : highest;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Monthly Trajectory',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headlineSm(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Pill(
                    'In vs Out',
                    color: AppColors.primary,
                    background: AppColors.surfaceHigh,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _legend(AppColors.income, 'In'),
            const SizedBox(width: 12),
            _legend(AppColors.expenseStrong, 'Out'),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildReadout(selected, monthlyData),
              const SizedBox(height: 14),
              SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var month = 1; month <= 12; month++)
                      Expanded(
                        child: _buildBar(
                          month,
                          monthlyData[month]!,
                          maxValue,
                          month == selected,
                        ),
                      ),
                  ],
                ),
              ),
              if (activeMonths.length > 1) ...[
                const SizedBox(height: 10),
                _buildExtremes(activeMonths, monthlyData),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Dot(color: color, size: 10),
        const SizedBox(width: 6),
        Text(label, style: AppText.labelXs(weight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildReadout(int? month, Map<int, Map<String, double>> monthlyData) {
    final decoration = BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
    );

    if (month == null) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: decoration,
        child: Text(
          'Tap a month to see its totals',
          textAlign: TextAlign.center,
          style: AppText.bodySm(),
        ),
      );
    }

    final data = monthlyData[month]!;
    final balance = data['balance']!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: decoration,
      child: Row(
        children: [
          Pill(
            _monthName(month, 'MMM yyyy').toUpperCase(),
            color: AppColors.primary,
            background: AppColors.primary.withValues(alpha: 0.2),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'In ${plainAmount(data['income']!)}'
              ' · Out ${plainAmount(data['expense']!)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodySm(),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            taka(balance, plus: true),
            style: AppText.labelMd(color: _signColor(balance), tabular: true),
          ),
        ],
      ),
    );
  }

  Widget _buildBar(
    int month,
    Map<String, double> data,
    double maxValue,
    bool selected,
  ) {
    const maxHeight = 100.0;
    final income = data['income']!;
    final expense = data['expense']!;
    double heightOf(double value) => maxValue <= 0 || value <= 0
        ? 0
        : (value / maxValue * maxHeight).clamp(2.0, maxHeight);
    final name = _monthName(month, 'MMM');

    return Semantics(
      button: true,
      selected: selected,
      label: '$name: in ${taka(income)}, out ${taka(expense)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _chartMonth = month),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _barColumn(heightOf(income), AppColors.income),
                  const SizedBox(width: 2),
                  _barColumn(heightOf(expense), AppColors.expenseStrong),
                ],
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: AppText.labelXs(
                      color: selected
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                      weight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barColumn(double height, Color color) {
    return Container(
      width: 6,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
      ),
    );
  }

  Widget _buildExtremes(
    List<int> activeMonths,
    Map<int, Map<String, double>> monthlyData,
  ) {
    double balanceOf(int month) => monthlyData[month]!['balance']!;
    final lowest = activeMonths.reduce(
      (a, b) => balanceOf(a) <= balanceOf(b) ? a : b,
    );
    final best = activeMonths.reduce(
      (a, b) => balanceOf(a) >= balanceOf(b) ? a : b,
    );

    return Row(
      children: [
        Flexible(
          child: Text(
            'Lowest: ${taka(balanceOf(lowest), decimals: false, plus: true)}'
            ' (${_monthName(lowest, 'MMM')})',
            overflow: TextOverflow.ellipsis,
            style: AppText.labelXs(weight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Best: ${taka(balanceOf(best), decimals: false, plus: true)}'
            ' (${_monthName(best, 'MMM')})',
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppText.labelXs(color: _signColor(balanceOf(best))),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySummary(List<RecordModel> yearlyRecords) {
    final categoryTotals = record.getCategoryTotals(yearlyRecords);
    if (categoryTotals.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: CategoryBreakdown(totals: categoryTotals),
    );
  }

  Widget _buildMonthlyList(
    Map<int, Map<String, double>> monthlyData,
    List<int> entries,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Monthly Summary', caption: '$selectedYear'),
        const SizedBox(height: 10),
        for (var month = 1; month <= 12; month++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: entries[month] == 0
                ? _buildEmptyMonth(month)
                : _buildMonthCard(month, monthlyData[month]!, entries[month]),
          ),
      ],
    );
  }

  Widget _monthBadge(int month) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _monthName(month, 'MMM').toUpperCase(),
            style: AppText.labelXs(color: AppColors.primary),
          ),
          Text(
            _monthName(month, 'yy'),
            style: AppText.labelXs(weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthCard(int month, Map<String, double> data, int count) {
    final balance = data['balance'] ?? 0.0;
    final status = switch (amountParts(balance, plus: true).sign) {
      '+' => 'Surplus',
      '-' => 'Deficit',
      _ => 'Net balance',
    };

    return SurfaceCard(
      onTap: () => _openMonth(month),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _monthBadge(month),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _monthName(month, 'MMMM'),
                      style: AppText.headlineSm(),
                    ),
                    Text(_entries(count), style: AppText.bodySm()),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    taka(balance, plus: true),
                    style: AppText.labelLg(
                      color: _signColor(balance),
                      weight: FontWeight.w700,
                      tabular: true,
                    ),
                  ),
                  Text(
                    status,
                    style: AppText.labelXs(color: _signColor(balance)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _monthFigure(
                  'Inflow',
                  data['income'] ?? 0.0,
                  AppColors.income,
                  CrossAxisAlignment.start,
                ),
                _monthFigure(
                  'Outflow',
                  data['expense'] ?? 0.0,
                  AppColors.expense,
                  CrossAxisAlignment.center,
                ),
                _monthFigure(
                  'Invested',
                  data['investment'] ?? 0.0,
                  AppColors.invest,
                  CrossAxisAlignment.end,
                ),
              ],
            ),
          ),
          LoanSummaryLine(
            given: data['loan'] ?? 0.0,
            repaid: data['loanRepaid'] ?? 0.0,
            textAlign: TextAlign.start,
            topPadding: 8,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'VIEW ${_monthName(month, 'MMMM').toUpperCase()} DAILY LEDGER',
                  style: AppText.labelXs(),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthFigure(
    String label,
    double value,
    Color color,
    CrossAxisAlignment alignment,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Text(label, style: AppText.labelXs(weight: FontWeight.w600)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              taka(value, decimals: false),
              style: AppText.labelLg(
                color: color,
                weight: FontWeight.w700,
                tabular: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMonth(int month) {
    return SurfaceCard(
      onTap: () => _openMonth(month),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          _monthBadge(month),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _monthName(month, 'MMMM'),
              style: AppText.labelLg(color: AppColors.onSurfaceVariant),
            ),
          ),
          Text('No entries', style: AppText.bodySm(color: AppColors.outline)),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

String _entries(int count) => count == 1 ? '1 entry' : '$count entries';

Color _signColor(double value) {
  if (amountParts(value).sign.isEmpty) return AppColors.onSurfaceVariant;
  return value > 0 ? AppColors.income : AppColors.expense;
}
