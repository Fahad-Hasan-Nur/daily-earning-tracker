import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/record_controller.dart';
import '../data/models/loan_model.dart';
import '../data/models/record_model.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/loan_widgets.dart';
import '../widgets/ui.dart';

class LoansPage extends StatelessWidget {
  /// Shown as the Loans tab rather than opened on its own.
  final bool embedded;
  final VoidCallback? onOpenProfile;

  const LoansPage({super.key, this.embedded = false, this.onOpenProfile});

  @override
  Widget build(BuildContext context) {
    final record = Get.find<RecordController>();

    final body = Obx(() {
      final error = record.loansError.value;
      if (record.loansLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      if (error != null) {
        return EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Loans could not be loaded',
          message: error,
        );
      }

      final loans = record.loans.toList();
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
        children: [
          _LoanSummary(loans: loans),
          const SizedBox(height: 24),
          SectionHeader(
            'Borrowers',
            badge: loans.length == 1 ? '1 loan' : '${loans.length} loans',
          ),
          const SizedBox(height: 10),
          if (loans.isEmpty)
            const EmptyState(
              icon: Icons.handshake_outlined,
              title: 'No loans yet',
              message: 'Choose Loan when you add a transaction.',
            )
          else
            for (final loan in loans)
              Padding(
                key: ValueKey(loan.id),
                padding: const EdgeInsets.only(bottom: 10),
                child: _LoanCard(loan: loan),
              ),
        ],
      );
    });

    if (!embedded) return PushedPage(title: 'Loans', body: body);
    return Column(
      children: [
        AppHeader(title: 'Loans', onProfile: onOpenProfile),
        Expanded(child: body),
      ],
    );
  }
}

class _LoanSummary extends StatelessWidget {
  final List<LoanModel> loans;

  const _LoanSummary({required this.loans});

  @override
  Widget build(BuildContext context) {
    final given = loans.fold(0.0, (total, loan) => total + loan.amount);
    final repaid = loans.fold(0.0, (total, loan) => total + loan.repaid);
    final outstanding = loans.fold(
      0.0,
      (total, loan) => total + loan.outstanding,
    );
    final open = loans.where((loan) => !loan.isSettled).length;

    return GlowCard(
      glow: AppColors.loan,
      secondGlow: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Dot(color: AppColors.loan),
              const SizedBox(width: 6),
              Text('OUTSTANDING', style: AppText.labelXs()),
            ],
          ),
          const SizedBox(height: 10),
          BigAmount(outstanding),
          const SizedBox(height: 2),
          Text(switch (open) {
            0 => 'No open loans',
            1 => '1 open loan awaiting repayment',
            _ => '$open open loans awaiting repayment',
          }, style: AppText.bodySm()),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatPillar(
                  icon: Icons.call_made_rounded,
                  label: 'Given',
                  value: taka(given, decimals: false),
                  color: AppColors.loan,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: StatPillar(
                  icon: Icons.call_received_rounded,
                  label: 'Repaid',
                  value: taka(repaid, decimals: false),
                  color: AppColors.income,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: StatPillar(
                  icon: Icons.handshake_outlined,
                  label: 'Open',
                  value: '$open of ${loans.length}',
                  color: AppColors.primary,
                  valueColor: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  final LoanModel loan;

  const _LoanCard({required this.loan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  // Hidden from screen readers: the amounts below say the same.
                  child: ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: loan.progress,
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceHigh,
                      color: AppColors.income,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _amount(
                      'Given',
                      loan.amount,
                      AppColors.onSurface,
                      CrossAxisAlignment.start,
                    ),
                    _amount(
                      'Repaid',
                      loan.repaid,
                      AppColors.income,
                      CrossAxisAlignment.center,
                    ),
                    _amount(
                      'Left',
                      loan.outstanding,
                      AppColors.loan,
                      CrossAxisAlignment.end,
                    ),
                  ],
                ),
                if (!loan.isSettled) ...[
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => Get.dialog(_RepaymentDialog(loan: loan)),
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: const Text('Receive Payment'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.15,
                      ),
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (loan.repayments.isNotEmpty)
            Semantics(container: true, child: _buildHistory()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const IconTile(Icons.person_outline_rounded, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loan.borrower,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.headlineSm(),
              ),
              const SizedBox(height: 2),
              Text(
                'Given ${DateFormat('dd MMM yyyy').format(loan.date)}',
                style: AppText.bodySm(),
              ),
            ],
          ),
        ),
        _StatusChip(status: loan.status),
        PopupMenuButton<String>(
          tooltip: 'Options',
          icon: const Icon(Icons.more_vert, size: 20, color: AppColors.outline),
          onSelected: (value) {
            if (value == 'edit') Get.dialog(_EditLoanDialog(loan: loan));
            if (value == 'delete') confirmDeleteEntry(loan.record);
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  const Icon(Icons.edit_outlined, size: 18),
                  const SizedBox(width: 10),
                  Text('Edit', style: AppText.bodyMd()),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Text('Delete', style: AppText.bodyMd(color: AppColors.error)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _amount(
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
              taka(value),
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

  Widget _buildHistory() {
    final count = loan.repayments.length;
    // Its own Material, so the card's background can't hide the ripple.
    return Material(
      type: MaterialType.transparency,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.only(right: 12),
        childrenPadding: EdgeInsets.zero,
        title: Text(
          count == 1 ? '1 payment received' : '$count payments received',
          style: AppText.labelMd(color: AppColors.primary),
        ),
        children: [for (final r in loan.repayments) _buildRepaymentRow(r)],
      ),
    );
  }

  Widget _buildRepaymentRow(RecordModel repayment) {
    return Row(
      children: [
        Expanded(
          child: Text(
            DateFormat('dd MMM yyyy').format(repayment.date),
            style: AppText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
        ),
        Text(
          '+${taka(repayment.amount)}',
          style: AppText.labelLg(
            color: AppColors.income,
            weight: FontWeight.w700,
            tabular: true,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          tooltip: 'Delete payment',
          onPressed: () => confirmDeleteEntry(repayment),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final LoanStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      LoanStatus.unpaid => ('Unpaid', AppColors.expense),
      LoanStatus.partiallyPaid => ('Partially paid', AppColors.loan),
      LoanStatus.paid => ('Paid', AppColors.income),
    };

    return Pill(label, color: color);
  }
}

class _RepaymentDialog extends StatefulWidget {
  final LoanModel loan;

  const _RepaymentDialog({required this.loan});

  @override
  State<_RepaymentDialog> createState() => _RepaymentDialogState();
}

class _RepaymentDialogState extends State<_RepaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  DateTime _date = DateTime.now();

  LoanModel get _loan => widget.loan;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final loanDay = DateTime(_loan.date.year, _loan.date.month, _loan.date.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(loanDay) ? loanDay : _date,
      firstDate: loanDay,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountCtrl.text);
    Get.back();
    Get.find<RecordController>().addLoanRepayment(_loan, amount, _date);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Payment from ${_loan.borrower}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Outstanding: ${taka(_loan.outstanding)}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount received',
                  prefixText: '৳ ',
                ),
                validator: (value) =>
                    _loan.repaymentError(double.tryParse(value ?? '')),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  // A plain number, so the field can still parse it.
                  onPressed: () =>
                      _amountCtrl.text = _loan.outstanding.toStringAsFixed(2),
                  child: const Text('Pay in full'),
                ),
              ),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date received',
                    prefixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                  child: Text(DateFormat('dd MMM yyyy').format(_date)),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        ElevatedButton(onPressed: _save, child: const Text('Save Payment')),
      ],
    );
  }
}

class _EditLoanDialog extends StatefulWidget {
  final LoanModel loan;

  const _EditLoanDialog({required this.loan});

  @override
  State<_EditLoanDialog> createState() => _EditLoanDialogState();
}

class _EditLoanDialogState extends State<_EditLoanDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _borrowerCtrl = TextEditingController(text: widget.loan.borrower);
  late final _amountCtrl = TextEditingController(
    text: widget.loan.amount.toStringAsFixed(2),
  );

  @override
  void dispose() {
    _borrowerCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountCtrl.text);
    final borrower = _borrowerCtrl.text.trim();
    Get.back();
    Get.find<RecordController>().updateLoan(widget.loan, amount, borrower);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit loan'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _borrowerCtrl,
                decoration: const InputDecoration(labelText: 'Given to'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount given',
                  prefixText: '৳ ',
                ),
                validator: (value) =>
                    widget.loan.amountEditError(double.tryParse(value ?? '')),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        ElevatedButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
