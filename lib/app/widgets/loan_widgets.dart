import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/record_controller.dart';
import '../data/models/record_model.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Explains the part of a balance that came from loans. Shows nothing when a
/// period has no loan activity, so the summaries look the same without loans.
class LoanSummaryLine extends StatelessWidget {
  final double given;
  final double repaid;
  final Color color;
  final double fontSize;
  final double topPadding;
  final TextAlign textAlign;

  const LoanSummaryLine({
    super.key,
    required this.given,
    required this.repaid,
    this.color = AppColors.onSurfaceVariant,
    this.fontSize = 12,
    this.topPadding = 4,
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    final parts = [
      if (given > 0) '${taka(given)} given',
      if (repaid > 0) '${taka(repaid)} repaid',
    ];
    if (parts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Text(
        'Loans: ${parts.join(' · ')}',
        textAlign: textAlign,
        style: AppText.bodySm(color: color).copyWith(fontSize: fontSize),
      ),
    );
  }
}

/// Asks before deleting a record, spelling out what happens to any loan it
/// belongs to.
void confirmDeleteEntry(RecordModel entry, {VoidCallback? onDeleted}) {
  Get.dialog(_DeleteEntryDialog(entry: entry, onDeleted: onDeleted));
}

class _DeleteEntryDialog extends StatelessWidget {
  final RecordModel entry;
  final VoidCallback? onDeleted;

  const _DeleteEntryDialog({required this.entry, this.onDeleted});

  @override
  Widget build(BuildContext context) {
    final record = Get.find<RecordController>();

    return AlertDialog(
      title: const Text('Delete record?'),
      content: Text(record.deleteWarning(entry)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          onPressed: () async {
            Navigator.of(context).pop();
            await record.deleteEntry(entry);
            onDeleted?.call();
          },
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
