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
import 'date_report_page.dart';

class MonthlyReportPage extends StatefulWidget {
  final DateTime? initialMonth;

  /// Shown inside the Analytics tab rather than opened on its own.
  final bool embedded;

  const MonthlyReportPage({
    super.key,
    this.initialMonth,
    this.embedded = false,
  });

  @override
  State<MonthlyReportPage> createState() => _MonthlyReportPageState();
}

class _MonthlyReportPageState extends State<MonthlyReportPage> {
  final record = Get.find<RecordController>();
  List<Map<String, dynamic>> dailyData = [];
  List<RecordModel> rangeRecords = [];
  bool loading = true;

  /// The chosen range. Both are null while showing the current month.
  DateTime? startDate;
  DateTime? endDate;

  @override
  void initState() {
    super.initState();
    final initialMonth = widget.initialMonth;
    if (initialMonth != null) {
      startDate = DateTime(initialMonth.year, initialMonth.month, 1);
      endDate = DateTime(
        initialMonth.year,
        initialMonth.month + 1,
        0,
        23,
        59,
        59,
      );
      fetchDailyData(from: startDate, to: endDate);
    } else {
      fetchDailyData();
    }
  }

  /// The range on screen, filling in the current month when none is chosen.
  DateTimeRange get _range {
    final start = startDate;
    final end = endDate;
    if (start != null && end != null) {
      return DateTimeRange(start: start, end: end);
    }
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month + 1, 0),
    );
  }

  Future<void> fetchDailyData({DateTime? from, DateTime? to}) async {
    setState(() {
      loading = true;
    });

    final DateTime rangeStart;
    final DateTime rangeEnd;
    if (from != null && to != null) {
      rangeStart = DateTime(from.year, from.month, from.day);
      rangeEnd = DateTime(to.year, to.month, to.day, 23, 59, 59);
    } else {
      final now = DateTime.now();
      rangeStart = DateTime(now.year, now.month, 1);
      rangeEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    }

    dailyData = await record.getDailySummaryForMonth(
      startDate: from,
      endDate: to,
    );
    rangeRecords = await record.getRecordsByDateRange(rangeStart, rangeEnd);

    if (!mounted) return;
    setState(() {
      loading = false;
    });
  }

  Future<void> _pickRange() async {
    final range = _range;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(
        start: DateTime(range.start.year, range.start.month, range.start.day),
        end: DateTime(range.end.year, range.end.month, range.end.day),
      ),
    );

    if (picked != null) {
      startDate = picked.start;
      endDate = picked.end;
      fetchDailyData(from: startDate, to: endDate);
    }
  }

  void _resetRange() {
    setState(() {
      startDate = null;
      endDate = null;
    });
    fetchDailyData();
  }

  double _rangeTotal(String type) => rangeRecords
      .where((r) => r.type == type)
      .fold(0.0, (total, r) => total + r.amount);

  int get totalDays => dailyData.length;

  double _dailyAverage(String key) {
    if (dailyData.isEmpty) return 0.0;
    final total = dailyData.fold(
      0.0,
      (running, item) => running + (item[key] ?? 0.0),
    );
    return total / dailyData.length;
  }

  String get _overviewTitle {
    final range = _range;
    final start = range.start;
    final end = range.end;
    final isWholeMonth =
        start.day == 1 &&
        end.year == start.year &&
        end.month == start.month &&
        end.day == DateTime(start.year, start.month + 1, 0).day;
    return isWholeMonth
        ? '${DateFormat('MMMM yyyy').format(start)} Overview'
        : 'Custom Range Overview';
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = loading
        ? const Center(child: CircularProgressIndicator())
        : CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(top: 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _pad(_buildMonthlyStatsHero()),
                      const SizedBox(height: 12),
                      _pad(_buildDateFilter()),
                      _buildCategorySummary(),
                      const SizedBox(height: 24),
                      _pad(
                        const SectionHeader(
                          'Daily Breakdown',
                          caption: 'Tap for details',
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
              if (dailyData.isEmpty)
                SliverToBoxAdapter(child: _buildEmptyState())
              else
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverList.separated(
                    itemCount: dailyData.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _buildDailyTile(dailyData[index]),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
                sliver: SliverToBoxAdapter(child: _buildSecondaryStats()),
              ),
            ],
          );

    if (widget.embedded) return body;
    return PushedPage(title: 'Monthly Report', body: body);
  }

  Widget _pad(Widget child) => Padding(padding: pagePadding, child: child);

  Widget _buildMonthlyStatsHero() {
    // Worked out from this page's own records. The controller's monthly totals
    // belong to the dashboard and always describe the current month.
    final income = _rangeTotal('income');
    final expense = _rangeTotal('expense');
    final investment = _rangeTotal('investment');

    return GlowCard(
      glow: AppColors.primary,
      secondGlow: AppColors.income,
      child: Column(
        children: [
          Text(
            _overviewTitle.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppText.labelLg(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          BigAmount(RecordModel.cashBalance(rangeRecords), centered: true),
          const SizedBox(height: 8),
          Pill(
            'Investment balance: ${taka(investment)}',
            icon: Icons.savings_outlined,
            color: AppColors.onSurfaceVariant,
            background: AppColors.surfaceHigh.withValues(alpha: 0.6),
          ),
          LoanSummaryLine(
            given: _rangeTotal(RecordModel.typeLoan),
            repaid: _rangeTotal(RecordModel.typeLoanRepayment),
            topPadding: 8,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceLowest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _heroStatItem(
                  'TOTAL IN',
                  income,
                  Icons.trending_up_rounded,
                  AppColors.income,
                ),
                _heroStatItem(
                  'TOTAL OUT',
                  expense,
                  Icons.trending_down_rounded,
                  AppColors.expense,
                ),
                _heroStatItem(
                  'INVESTED',
                  investment,
                  Icons.diamond_outlined,
                  AppColors.invest,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _CashflowRatio(
            income: income,
            expense: expense,
            investment: investment,
          ),
        ],
      ),
    );
  }

  Widget _heroStatItem(String label, double value, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelXs(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              taka(value, decimals: false),
              style: AppText.headlineSm(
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

  Widget _buildDateFilter() {
    final range = _range;

    return SurfaceCard(
      onTap: _pickRange,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const IconTile(
            Icons.calendar_month_rounded,
            color: AppColors.primary,
            size: 48,
            background: AppColors.surfaceHigh,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DATE RANGE', style: AppText.labelXs()),
                const SizedBox(height: 2),
                Text(
                  "${DateFormat('dd/MM').format(range.start)} - "
                  "${DateFormat('dd/MM/yy').format(range.end)}",
                  style: AppText.headlineMd(tabular: true),
                ),
              ],
            ),
          ),
          if (startDate != null)
            IconButton(
              onPressed: _resetRange,
              tooltip: 'Back to this month',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surfaceHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                fixedSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
    );
  }

  Widget _buildDailyTile(Map<String, dynamic> day) {
    final parts = day['date'].split('-');
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final balance = day['balance'] as double;

    return SurfaceCard(
      onTap: () async {
        await Get.to(() => DateReportPage(selectedDate: date));
        // That day may have changed while it was open.
        if (mounted) fetchDailyData(from: startDate, to: endDate);
      },
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('dd').format(date),
                  style: AppText.headlineMd(tabular: true),
                ),
                Text(
                  DateFormat('MMM').format(date).toUpperCase(),
                  style: AppText.labelXs(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _dailyValueItem('In', day['income']!, AppColors.income),
                    _dailyValueItem('Out', day['expense']!, AppColors.expense),
                    _dailyValueItem(
                      'Invest',
                      day['investment']!,
                      AppColors.invest,
                    ),
                    _dailyValueItem(
                      'Balance',
                      balance,
                      balance < 0 ? AppColors.expense : AppColors.onSurface,
                    ),
                  ],
                ),
                LoanSummaryLine(
                  given: day['loan']!,
                  repaid: day['loanRepaid']!,
                  fontSize: 11,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _dailyValueItem(String label, double value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.labelXs(weight: FontWeight.w600)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              plainAmount(value),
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

  Widget _buildCategorySummary() {
    final categoryTotals = record.getCategoryTotals(rangeRecords);
    if (categoryTotals.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: CategoryBreakdown(totals: categoryTotals),
    );
  }

  Widget _buildSecondaryStats() {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          _miniStat('DAYS', '$totalDays', AppColors.onSurface),
          _miniStat(
            'AVG IN',
            plainAmount(_dailyAverage('income')),
            AppColors.income,
          ),
          _miniStat(
            'AVG OUT',
            plainAmount(_dailyAverage('expense')),
            AppColors.expense,
          ),
          _miniStat(
            'AVG INVEST',
            plainAmount(_dailyAverage('investment')),
            AppColors.invest,
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: AppText.labelXs()),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppText.headlineMd(color: color, tabular: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const EmptyState(
      icon: Icons.query_stats_rounded,
      title: 'No data found for this range',
    );
  }
}

/// How the range's money split between income, spending and investing.
class _CashflowRatio extends StatelessWidget {
  final double income;
  final double expense;
  final double investment;

  const _CashflowRatio({
    required this.income,
    required this.expense,
    required this.investment,
  });

  @override
  Widget build(BuildContext context) {
    final parts = [
      (income, AppColors.income),
      (expense, AppColors.expense),
      (investment, AppColors.invest),
    ].where((part) => part.$1 > 0).toList();
    final total = parts.fold(0.0, (running, part) => running + part.$1);
    final overspent = expense + investment > income;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Cashflow ratio',
              style: AppText.labelXs(weight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: total > 0
                  ? Text(
                      overspent
                          ? 'Outflow + Invest > Inflow'
                          : 'Inflow covers outflow',
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelXs(
                        color: overspent ? AppColors.expense : AppColors.income,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Hidden from screen readers: the totals above say the same.
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 6,
              child: total == 0
                  ? const ColoredBox(color: AppColors.surfaceHigh)
                  : Row(
                      // Segments have no content, so they need the full height.
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (amount, color) in parts)
                          Expanded(
                            flex: (amount / total * 1000).round().clamp(
                              1,
                              1000,
                            ),
                            child: ColoredBox(color: color),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
