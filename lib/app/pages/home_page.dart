import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/record_controller.dart';
import '../data/models/record_model.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/loan_widgets.dart';
import '../widgets/record_widgets.dart';
import '../widgets/transaction_form.dart';
import '../widgets/ui.dart';
import 'analytics_page.dart';

/// The Dashboard tab.
class HomePage extends StatefulWidget {
  final ValueChanged<ReportPeriod> onOpenReport;
  final VoidCallback onOpenLoans;
  final VoidCallback onOpenProfile;

  const HomePage({
    super.key,
    required this.onOpenReport,
    required this.onOpenLoans,
    required this.onOpenProfile,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _form = GlobalKey<TransactionFormState>();
  final _formCard = GlobalKey();

  /// Switches the form to [type] and brings it into view.
  void _startEntry(String type) {
    _form.currentState?.selectType(type, focusAmount: true);
    final formContext = _formCard.currentContext;
    if (formContext != null) {
      Scrollable.ensureVisible(
        formContext,
        alignment: 0.05,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = Get.find<RecordController>();

    return Column(
      children: [
        AppHeader(title: 'Dashboard', onProfile: widget.onOpenProfile),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _pad(
                  _BalanceCard(
                    record: record,
                    onTap: () => widget.onOpenReport(ReportPeriod.monthly),
                  ),
                ),
                const SizedBox(height: 12),
                _pad(
                  _YearCard(
                    record: record,
                    onTap: () => widget.onOpenReport(ReportPeriod.yearly),
                  ),
                ),
                const SizedBox(height: 12),
                _pad(_LoansBanner(record: record, onTap: widget.onOpenLoans)),
                const SizedBox(height: 12),
                _pad(_QuickActions(onSelected: _startEntry)),
                const SizedBox(height: 16),
                _pad(
                  SurfaceCard(
                    key: _formCard,
                    color: AppColors.surface,
                    child: TransactionForm(key: _form),
                  ),
                ),
                const SizedBox(height: 28),
                _pad(_TodayHeader(record: record)),
                const SizedBox(height: 10),
                _pad(_TodayTotals(record: record)),
                Obx(() {
                  final totals = record.getCategoryTotals(record.records);
                  if (totals.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: CategoryBreakdown(totals: totals),
                  );
                }),
                const SizedBox(height: 16),
                _pad(
                  Obx(() {
                    if (record.records.isEmpty) {
                      return const EmptyState(
                        icon: Icons.receipt_long_rounded,
                        title: 'No transactions today',
                        message: 'Add one with the form above or the + button.',
                      );
                    }
                    return Column(
                      children: [
                        for (final r in record.records)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TransactionTile(record: r),
                          ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _pad(Widget child) => Padding(padding: pagePadding, child: child);
}

/// This month's cash balance and its make-up.
class _BalanceCard extends StatelessWidget {
  final RecordController record;
  final VoidCallback onTap;

  const _BalanceCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      onTap: onTap,
      child: Obx(() {
        final todayNet = record.balance.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Dot(color: AppColors.income),
                const SizedBox(width: 6),
                Expanded(child: Text('CASH BALANCE', style: AppText.labelXs())),
                Pill(
                  DateFormat('MMMM yyyy').format(DateTime.now()),
                  color: AppColors.primary,
                  icon: Icons.calendar_month_rounded,
                ),
              ],
            ),
            const SizedBox(height: 10),
            BigAmount(record.monthlyBalance.value),
            const SizedBox(height: 2),
            Text(
              'Investment balance: '
              '${taka(record.monthlyTotalInvestment.value)}',
              style: AppText.bodySm(),
            ),
            LoanSummaryLine(
              given: record.monthlyTotalLoanGiven.value,
              repaid: record.monthlyTotalLoanRepaid.value,
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.show_chart_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "Today's net",
                      style: AppText.labelXs(weight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    taka(todayNet, plus: true),
                    style: AppText.labelMd(
                      color: _signColor(todayNet),
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatPillar(
                    icon: Icons.arrow_downward_rounded,
                    label: 'Inflow',
                    value: taka(
                      record.monthlyTotalIncome.value,
                      decimals: false,
                      plus: true,
                    ),
                    color: AppColors.income,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: StatPillar(
                    icon: Icons.arrow_upward_rounded,
                    label: 'Outflow',
                    value: taka(
                      -record.monthlyTotalExpense.value,
                      decimals: false,
                    ),
                    color: AppColors.expense,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: StatPillar(
                    icon: Icons.savings_outlined,
                    label: 'Invested',
                    value: taka(
                      record.monthlyTotalInvestment.value,
                      decimals: false,
                    ),
                    color: AppColors.invest,
                    valueColor: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

/// The year so far, linking to the yearly report.
class _YearCard extends StatelessWidget {
  final RecordController record;
  final VoidCallback onTap;

  const _YearCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      child: Obx(
        () => Row(
          children: [
            const IconTile(
              Icons.calendar_month_rounded,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${DateTime.now().year} CASH BALANCE',
                    style: AppText.labelXs(),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    taka(record.yearlyBalance.value),
                    style: AppText.headlineSm(
                      color: _balanceColor(record.yearlyBalance.value),
                      tabular: true,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'In ${taka(record.yearlyTotalIncome.value, decimals: false)}'
                    ' · Out ${taka(record.yearlyTotalExpense.value, decimals: false)}'
                    ' · Invested '
                    '${taka(record.yearlyTotalInvestment.value, decimals: false)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySm(),
                  ),
                  LoanSummaryLine(
                    given: record.yearlyTotalLoanGiven.value,
                    repaid: record.yearlyTotalLoanRepaid.value,
                    textAlign: TextAlign.start,
                    topPadding: 2,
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
      ),
    );
  }
}

class _LoansBanner extends StatelessWidget {
  final RecordController record;
  final VoidCallback onTap;

  const _LoansBanner({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      child: Obx(() {
        final openLoans = record.openLoanCount;
        return Row(
          children: [
            const IconTile(Icons.handshake_outlined, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('LOANS GIVEN OUT', style: AppText.labelXs()),
                      const SizedBox(width: 6),
                      const Dot(color: AppColors.primary, size: 6),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          taka(record.totalLoanOutstanding),
                          overflow: TextOverflow.ellipsis,
                          style: AppText.headlineSm(tabular: true),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text('due', style: AppText.bodySm()),
                    ],
                  ),
                  Text(switch (openLoans) {
                    0 => 'No open loans',
                    1 => '1 open loan',
                    _ => '$openLoans open loans',
                  }, style: AppText.bodySm()),
                ],
              ),
            ),
            const Pill(
              'Details',
              color: AppColors.primary,
              background: AppColors.surfaceHigh,
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        );
      }),
    );
  }
}

/// Shortcuts that switch the form to a transaction type.
class _QuickActions extends StatelessWidget {
  final ValueChanged<String> onSelected;

  const _QuickActions({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _action(
          'income',
          '+ Income',
          Icons.add_circle_outline,
          AppColors.income,
        ),
        const SizedBox(width: 6),
        _action(
          'expense',
          '- Expense',
          Icons.remove_circle_outline,
          AppColors.expense,
        ),
        const SizedBox(width: 6),
        _action(
          'investment',
          'Invest',
          Icons.auto_graph_rounded,
          AppColors.invest,
        ),
        const SizedBox(width: 6),
        _action(
          RecordModel.typeLoan,
          'New Loan',
          Icons.payments_outlined,
          AppColors.loan,
        ),
      ],
    );
  }

  Widget _action(String type, String label, IconData icon, Color color) {
    return Expanded(
      child: SurfaceCard(
        onTap: () => onSelected(type),
        radius: 12,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          children: [
            IconTile(icon, color: color, size: 36),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppText.labelXs(color: AppColors.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayHeader extends StatelessWidget {
  final RecordController record;

  const _TodayHeader({required this.record});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SectionHeader(
        'Recent Transactions',
        badge: '${record.records.length} today',
        caption: DateFormat('dd MMM yyyy').format(DateTime.now()),
        captionColor: AppColors.outline,
      ),
    );
  }
}

/// Today's totals by type.
class _TodayTotals extends StatelessWidget {
  final RecordController record;

  const _TodayTotals({required this.record});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Obx(
        () => Column(
          children: [
            Row(
              children: [
                _total('In', record.totalIncome.value, AppColors.income),
                _total('Out', record.totalExpense.value, AppColors.expense),
                _total(
                  'Invest',
                  record.totalInvestment.value,
                  AppColors.invest,
                ),
                _total(
                  'Net day',
                  record.balance.value,
                  _balanceColor(record.balance.value),
                ),
              ],
            ),
            LoanSummaryLine(
              given: record.totalLoanGiven.value,
              repaid: record.totalLoanRepaid.value,
              topPadding: 8,
            ),
          ],
        ),
      ),
    );
  }

  Widget _total(String label, double value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: AppText.labelXs(weight: FontWeight.w600)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              plainAmount(value),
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
}

Color _signColor(double value) {
  if (amountParts(value).sign.isEmpty) return AppColors.onSurfaceVariant;
  return value > 0 ? AppColors.income : AppColors.expense;
}

Color _balanceColor(double value) =>
    amountParts(value).sign == '-' ? AppColors.expense : AppColors.onSurface;
