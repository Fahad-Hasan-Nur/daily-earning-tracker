import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/record_controller.dart';
import '../data/models/category_model.dart';
import '../data/models/record_model.dart';
import '../pages/loans_page.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'loan_widgets.dart';
import 'transaction_form.dart';
import 'ui.dart';

/// How a type of record looks in lists.
class TxVisual {
  final Color color;
  final IconData icon;

  /// Whether the record adds to or takes from the cash balance.
  final String sign;
  final String label;

  const TxVisual(this.color, this.icon, this.sign, this.label);

  static TxVisual of(String type) => switch (type) {
    'income' => const TxVisual(
      AppColors.income,
      Icons.add_rounded,
      '+',
      'Income',
    ),
    'investment' => const TxVisual(
      AppColors.invest,
      Icons.savings_outlined,
      '-',
      'Invest',
    ),
    RecordModel.typeLoan => const TxVisual(
      AppColors.loan,
      Icons.call_made_rounded,
      '-',
      'Loan',
    ),
    RecordModel.typeLoanRepayment => const TxVisual(
      AppColors.income,
      Icons.call_received_rounded,
      '+',
      'Repaid',
    ),
    _ => const TxVisual(
      AppColors.expense,
      Icons.remove_rounded,
      '-',
      'Expense',
    ),
  };
}

/// A record in a transaction list, with a menu to edit or delete it.
class TransactionTile extends StatelessWidget {
  final RecordModel record;

  /// Called after the record is edited or deleted, for screens that don't
  /// listen for changes themselves.
  final VoidCallback? onChanged;

  const TransactionTile({super.key, required this.record, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final visual = TxVisual.of(record.type);

    return SurfaceCard(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      child: Row(
        children: [
          IconTile(visual.icon, color: visual.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headlineSm(),
                ),
                const SizedBox(height: 4),
                // The badge sits under the title, so narrow phones don't
                // squeeze the title down to a few letters.
                Row(
                  children: [
                    Pill(visual.label, color: visual.color),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('hh:mm a').format(record.date),
                      style: AppText.bodySm(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${visual.sign}${taka(record.amount)}',
            style: AppText.labelLg(
              color: visual.color,
              weight: FontWeight.w700,
              tabular: true,
            ),
          ),
          _buildMenu(),
        ],
      ),
    );
  }

  Widget _buildMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Options',
      icon: const Icon(Icons.more_vert, size: 20, color: AppColors.outline),
      onSelected: (value) async {
        if (value == 'delete') {
          confirmDeleteEntry(record, onDeleted: onChanged);
        } else if (record.isLoanEntry) {
          await Get.to(() => const LoansPage());
          onChanged?.call();
        } else {
          showEditRecordDialog(record, onSaved: onChanged);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'edit',
          child: _MenuRow(
            Icons.edit_outlined,
            record.isLoanEntry ? 'Manage in Loans' : 'Edit',
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: _MenuRow(
            Icons.delete_outline,
            'Delete',
            color: AppColors.error,
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MenuRow(this.icon, this.label, {this.color = AppColors.onSurface});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(label, style: AppText.bodyMd(color: color)),
      ],
    );
  }
}

/// Totals per category as a row of cards, each showing its share of the
/// whole. Tapping a card lists that category's entries with their dates.
///
/// Spans the full width so the cards can scroll edge to edge. Brings its own
/// top spacing, so nothing is left behind when there are no categories.
class CategoryBreakdown extends StatelessWidget {
  static const _palette = [
    AppColors.primary,
    AppColors.income,
    AppColors.expense,
    AppColors.loan,
  ];

  /// The records to break down. Loans and repayments are left out, since
  /// they have their own summary.
  final List<RecordModel> records;

  const CategoryBreakdown({super.key, required this.records});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RecordController>();
    final totals = controller.getCategoryTotals(records);
    if (totals.isEmpty) return const SizedBox.shrink();

    final categories = controller.categories;
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sum = entries.fold(0.0, (total, entry) => total + entry.value);

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: pagePadding,
            child: SectionHeader(
              'Category Breakdown',
              caption: '${entries.length} active',
              captionColor: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: pagePadding,
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final entry = entries[index];
                final category = categories.firstWhere(
                  (category) => category.id == entry.key,
                  orElse: CategoryModel.other,
                );
                final color = _palette[index % _palette.length];
                return _CategoryCard(
                  name: category.name,
                  total: entry.value,
                  share: sum == 0 ? 0 : (entry.value / sum).clamp(0.0, 1.0),
                  color: color,
                  onTap: () => _CategoryEntriesSheet.show(
                    context,
                    name: category.name,
                    color: color,
                    entries: [
                      for (final r in records)
                        if (!r.isLoanEntry && r.categoryId == entry.key) r,
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final double total;
  final double share;
  final Color color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.name,
    required this.total,
    required this.share,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: SurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            IconTile(Icons.sell_outlined, color: color, size: 34),
            const Spacer(),
            Pill(
              '${(share * 100).round()}%',
              color: AppColors.onSurfaceVariant,
              background: AppColors.surface,
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelXs(),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                taka(total),
                style: AppText.headlineSm(tabular: true),
              ),
            ),
          ],
        ),
        // Hidden from screen readers: the percentage says the same.
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 6,
              backgroundColor: AppColors.surface,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Every entry in one category, oldest first, each with its date.
class _CategoryEntriesSheet extends StatelessWidget {
  final String name;
  final Color color;
  final List<RecordModel> entries;

  const _CategoryEntriesSheet({
    required this.name,
    required this.color,
    required this.entries,
  });

  static Future<void> show(
    BuildContext context, {
    required String name,
    required Color color,
    required List<RecordModel> entries,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _CategoryEntriesSheet(name: name, color: color, entries: entries),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
    final total = sorted.fold(0.0, (running, r) => running + r.amount);
    // Type badges only help when a category holds more than one type.
    final showType = sorted.map((r) => r.type).toSet().length > 1;
    // The date tile has no year, so name it when the entries span years.
    final showYear =
        sorted.isNotEmpty && sorted.first.date.year != sorted.last.date.year;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 1,
      builder: (context, scrollController) => CustomScrollView(
        controller: scrollController,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  IconTile(Icons.sell_outlined, color: color, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.headlineMd(),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sorted.length == 1
                              ? '1 entry'
                              : '${sorted.length} entries',
                          style: AppText.bodySm(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(taka(total), style: AppText.headlineSm(tabular: true)),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.separated(
              itemCount: sorted.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) => _CategoryEntryRow(
                record: sorted[index],
                showType: showType,
                showYear: showYear,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryEntryRow extends StatelessWidget {
  final RecordModel record;
  final bool showType;
  final bool showYear;

  const _CategoryEntryRow({
    required this.record,
    required this.showType,
    required this.showYear,
  });

  @override
  Widget build(BuildContext context) {
    final visual = TxVisual.of(record.type);

    return SurfaceCard(
      color: AppColors.surfaceHigh,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          DateTile(record.date, background: AppColors.surfaceHighest),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat(
                    showYear ? 'EEEE, yyyy' : 'EEEE',
                  ).format(record.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg(),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (showType) ...[
                      Pill(visual.label, color: visual.color),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      DateFormat('hh:mm a').format(record.date),
                      style: AppText.bodySm(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${visual.sign}${taka(record.amount)}',
            style: AppText.labelLg(
              color: visual.color,
              weight: FontWeight.w700,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }
}
