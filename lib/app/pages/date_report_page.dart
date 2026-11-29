import 'package:daily_income_tracker/app/data/models/record_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/record_controller.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/loan_widgets.dart';
import '../widgets/record_widgets.dart';
import '../widgets/transaction_form.dart';
import '../widgets/ui.dart';

class DateReportPage extends StatefulWidget {
  final DateTime? selectedDate;

  /// Shown inside the Analytics tab rather than opened on its own.
  final bool embedded;

  const DateReportPage({super.key, this.selectedDate, this.embedded = false});

  @override
  State<DateReportPage> createState() => _DateReportPageState();
}

class _DateReportPageState extends State<DateReportPage> {
  DateTime _selectedDate = DateTime.now();

  final RecordController record = Get.find<RecordController>();

  final RxList<RecordModel> dateRecords = <RecordModel>[].obs;
  final RxDouble totalIncome = 0.0.obs;
  final RxDouble totalExpense = 0.0.obs;
  final RxDouble totalInvestment = 0.0.obs;
  final RxDouble totalLoanGiven = 0.0.obs;
  final RxDouble totalLoanRepaid = 0.0.obs;
  final RxDouble balance = 0.0.obs;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate ?? DateTime.now();
    fetchDateRecords();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
      fetchDateRecords();
    }
  }

  Future<void> fetchDateRecords() async {
    final startOfDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final endOfDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      23,
      59,
      59,
    );

    final results = await record.getRecordsByDateRange(startOfDay, endOfDay);
    dateRecords.value = results;

    totalIncome.value = dateRecords
        .where((e) => e.type == 'income')
        .fold(0.0, (a, b) => a + b.amount);
    totalExpense.value = dateRecords
        .where((e) => e.type == 'expense')
        .fold(0.0, (a, b) => a + b.amount);
    totalInvestment.value = dateRecords
        .where((e) => e.type == 'investment')
        .fold(0.0, (a, b) => a + b.amount);
    totalLoanGiven.value = dateRecords
        .where((e) => e.isLoan)
        .fold(0.0, (a, b) => a + b.amount);
    totalLoanRepaid.value = dateRecords
        .where((e) => e.isLoanRepayment)
        .fold(0.0, (a, b) => a + b.amount);
    balance.value = RecordModel.cashBalance(dateRecords);
  }

  void _refresh() {
    if (mounted) fetchDateRecords();
  }

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _pad(_buildDayHeroSummary()),
          const SizedBox(height: 12),
          _pad(_buildDateSelector()),
          const SizedBox(height: 24),
          _pad(const SectionHeader('Add Transaction')),
          const SizedBox(height: 10),
          _pad(
            SurfaceCard(
              color: AppColors.surface,
              child: TransactionForm(
                fixedDate: _selectedDate,
                showHeader: false,
                onSaved: _refresh,
              ),
            ),
          ),
          Obx(() {
            final totals = record.getCategoryTotals(dateRecords);
            if (totals.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 24),
              child: CategoryBreakdown(totals: totals),
            );
          }),
          const SizedBox(height: 24),
          _pad(
            Obx(
              () => SectionHeader(
                'Transactions',
                badge: dateRecords.length == 1
                    ? '1 item'
                    : '${dateRecords.length} items',
              ),
            ),
          ),
          const SizedBox(height: 10),
          _pad(
            Obx(() {
              if (dateRecords.isEmpty) {
                return const EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No transactions found for this day',
                );
              }
              return Column(
                children: [
                  for (final r in dateRecords)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TransactionTile(record: r, onChanged: _refresh),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );

    if (widget.embedded) return body;
    return PushedPage(title: 'Daily Report', body: body);
  }

  Widget _pad(Widget child) => Padding(padding: pagePadding, child: child);

  Widget _buildDayHeroSummary() {
    return GlowCard(
      child: Obx(
        () => Column(
          children: [
            Text(
              DateFormat('EEEE, dd MMMM').format(_selectedDate),
              style: AppText.labelLg(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
            BigAmount(balance.value, centered: true),
            const SizedBox(height: 8),
            Pill(
              'Investment balance: ${taka(totalInvestment.value)}',
              icon: Icons.account_balance_wallet_outlined,
              color: AppColors.onSurfaceVariant,
              background: AppColors.surfaceHigh.withValues(alpha: 0.6),
            ),
            LoanSummaryLine(
              given: totalLoanGiven.value,
              repaid: totalLoanRepaid.value,
              topPadding: 8,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatPillar(
                    icon: Icons.arrow_downward_rounded,
                    label: 'INFLOW',
                    value: taka(totalIncome.value, decimals: false),
                    color: AppColors.income,
                    centered: true,
                    colorLabel: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatPillar(
                    icon: Icons.arrow_upward_rounded,
                    label: 'OUTFLOW',
                    value: taka(totalExpense.value, decimals: false),
                    color: AppColors.expense,
                    centered: true,
                    colorLabel: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatPillar(
                    icon: Icons.savings_outlined,
                    label: 'INVESTED',
                    value: taka(totalInvestment.value, decimals: false),
                    color: AppColors.invest,
                    centered: true,
                    colorLabel: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return SurfaceCard(
      onTap: _pickDate,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const IconTile(
            Icons.calendar_today_outlined,
            color: AppColors.primary,
            size: 48,
            background: AppColors.surfaceHigh,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SELECTED REPORT DATE', style: AppText.labelXs()),
                const SizedBox(height: 2),
                Text(
                  DateFormat('dd MMM yyyy').format(_selectedDate),
                  style: AppText.headlineMd(),
                ),
              ],
            ),
          ),
          const IconTile(
            Icons.edit_calendar_outlined,
            color: AppColors.onSurfaceVariant,
            size: 44,
            background: AppColors.surfaceHigh,
          ),
        ],
      ),
    );
  }
}
