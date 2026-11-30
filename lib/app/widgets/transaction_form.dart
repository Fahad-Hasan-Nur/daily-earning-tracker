import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/record_controller.dart';
import '../data/models/category_model.dart';
import '../data/models/record_model.dart';
import '../theme/app_theme.dart';
import 'ui.dart';

/// The form for adding income, expenses, investments and loans.
class TransactionForm extends StatefulWidget {
  /// The day new records go on. When null the form has its own date picker,
  /// starting on today.
  final DateTime? fixedDate;
  final bool showHeader;

  /// Called as soon as a valid transaction is sent, without waiting for it
  /// to be saved.
  final VoidCallback? onSubmitted;

  /// Called once the transaction has been saved.
  final VoidCallback? onSaved;

  const TransactionForm({
    super.key,
    this.fixedDate,
    this.showHeader = true,
    this.onSubmitted,
    this.onSaved,
  });

  @override
  State<TransactionForm> createState() => TransactionFormState();
}

class TransactionFormState extends State<TransactionForm> {
  static const _types = [
    ('income', 'Income'),
    ('expense', 'Expense'),
    ('investment', 'Invest'),
    (RecordModel.typeLoan, 'Loan'),
  ];

  final _record = Get.find<RecordController>();
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _detailCtrl = TextEditingController();
  final _borrowerCtrl = TextEditingController();
  final _amountFocus = FocusNode();

  String _type = 'income';
  late String _categoryId = _record.categories.first.id;
  DateTime _date = DateTime.now();

  bool get _isLoan => _type == RecordModel.typeLoan;

  CategoryModel get _category => _record.categories.firstWhere(
    (category) => category.id == _categoryId,
    orElse: CategoryModel.other,
  );

  @override
  void initState() {
    super.initState();
    // The detail starts as the category's name and can be changed.
    _detailCtrl.text = _category.name;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _detailCtrl.dispose();
    _borrowerCtrl.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  /// Switches the form to [type], such as 'expense' or a loan.
  void selectType(String type, {bool focusAmount = false}) {
    setState(() => _type = type);
    if (focusAmount) _amountFocus.requestFocus();
  }

  void _selectCategory(CategoryModel category) {
    setState(() => _categoryId = category.id);
    _detailCtrl.text = category.name;
  }

  Future<void> _createCategory() async {
    final category = await showCreateCategoryDialog();
    if (category != null && mounted) _selectCategory(category);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String? _validateAmount(String? value) {
    final amount = double.tryParse(value ?? '');
    if (amount == null) return 'Enter an amount';
    if (_isLoan && (!amount.isFinite || amount <= 0)) {
      return 'Enter an amount above 0';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountCtrl.text);
    final date = widget.fixedDate ?? _date;
    final Future<void> saving;
    if (_isLoan) {
      saving = _record.addLoan(amount, _borrowerCtrl.text.trim(), date);
      _borrowerCtrl.clear();
    } else {
      final category = _category;
      final detail = _detailCtrl.text.trim();
      saving = _record.addRecord(
        amount,
        _type,
        date,
        category.id,
        detail.isEmpty ? category.name : detail,
      );
      _detailCtrl.text = category.name;
    }
    _amountCtrl.clear();

    widget.onSubmitted?.call();
    await saving;
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeader) ...[
            _buildHeader(),
            const SizedBox(height: 14),
          ],
          SegmentedTabs<String>(
            items: _types,
            selected: _type,
            onChanged: selectType,
          ),
          const SizedBox(height: 14),
          _AmountField(
            controller: _amountCtrl,
            focusNode: _amountFocus,
            validator: _validateAmount,
          ),
          const SizedBox(height: 14),
          if (_isLoan) ...[
            const _FieldLabel('Given to'),
            TextFormField(
              controller: _borrowerCtrl,
              decoration: const InputDecoration(
                hintText: "Borrower's name",
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Enter a name' : null,
            ),
          ] else ...[
            const _FieldLabel('Category'),
            _buildCategoryChips(),
            const SizedBox(height: 14),
            const _FieldLabel('Category detail'),
            TextFormField(
              controller: _detailCtrl,
              decoration: const InputDecoration(
                hintText: 'Category detail',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter category detail'
                  : null,
            ),
          ],
          if (widget.fixedDate == null) ...[
            const SizedBox(height: 12),
            _buildDateRow(),
          ],
          const SizedBox(height: 18),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.indigoGlow.withValues(alpha: 0.35),
                  blurRadius: 24,
                  spreadRadius: -2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.save_outlined, size: 20),
              label: const Text('Save Transaction'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.edit_note_rounded, size: 22, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text('Add Transaction', style: AppText.headlineSm()),
          ),
        ),
        const Pill(
          'BDT / ৳',
          color: AppColors.onSurfaceVariant,
          background: AppColors.surfaceHigh,
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: Obx(
        () => ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final category in _record.categories)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _CategoryChip(
                  label: category.name,
                  selected: category.id == _categoryId,
                  onTap: () => _selectCategory(category),
                ),
              ),
            _AddCategoryChip(onTap: _createCategory),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRow() {
    final radius = BorderRadius.circular(12);

    return Material(
      color: AppColors.surfaceHigh,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: _pickDate,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text('Record date', style: AppText.bodyMd())),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('dd MMM yyyy').format(_date),
                      style: AppText.labelMd(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.expand_more_rounded,
                      size: 16,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text.toUpperCase(), style: AppText.labelXs()),
    );
  }
}

/// The amount, typed large beside the taka symbol.
class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final FormFieldValidator<String> validator;

  const _AmountField({
    required this.controller,
    required this.focusNode,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Text('৳', style: AppText.display(color: AppColors.primary)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              label: 'Amount in taka',
              child: TextFormField(
                controller: controller,
                focusNode: focusNode,
                validator: validator,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppText.display(),
                decoration: InputDecoration(
                  hintText: '0.00',
                  hintStyle: AppText.display(
                    color: AppColors.outline.withValues(alpha: 0.4),
                  ),
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Clear amount',
            onPressed: () {
              controller.clear();
              focusNode.requestFocus();
            },
            icon: const Icon(Icons.backspace_outlined, size: 20),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.2)
            : AppColors.surfaceHigh,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? Icons.check_rounded : Icons.sell_outlined,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 5),
                Text(label, style: AppText.labelMd(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddCategoryChip extends StatelessWidget {
  final VoidCallback onTap;

  const _AddCategoryChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Create category',
      child: Material(
        color: AppColors.surfaceHigh,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 36,
            child: Icon(
              Icons.add_rounded,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for a new category's name and saves it. Resolves to the category,
/// or null if the dialog was dismissed or saving failed.
Future<CategoryModel?> showCreateCategoryDialog() {
  return Get.dialog<CategoryModel>(const _CreateCategoryDialog());
}

class _CreateCategoryDialog extends StatefulWidget {
  const _CreateCategoryDialog();

  @override
  State<_CreateCategoryDialog> createState() => _CreateCategoryDialogState();
}

class _CreateCategoryDialogState extends State<_CreateCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final category = await Get.find<RecordController>().addCategory(
      _nameCtrl.text,
    );
    if (mounted) Navigator.of(context).pop(category);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New category'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Category name',
            prefixIcon: Icon(Icons.sell_outlined),
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Category name cannot be empty'
              : null,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Add')),
      ],
    );
  }
}

/// Lets the amount and detail of an income, expense or investment be
/// changed.
void showEditRecordDialog(RecordModel record, {VoidCallback? onSaved}) {
  Get.dialog(_EditRecordDialog(record: record, onSaved: onSaved));
}

class _EditRecordDialog extends StatefulWidget {
  final RecordModel record;
  final VoidCallback? onSaved;

  const _EditRecordDialog({required this.record, this.onSaved});

  @override
  State<_EditRecordDialog> createState() => _EditRecordDialogState();
}

class _EditRecordDialogState extends State<_EditRecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amountCtrl = TextEditingController(
    text: widget.record.amount.toString(),
  );
  late final _detailCtrl = TextEditingController(text: widget.record.category);

  @override
  void dispose() {
    _amountCtrl.dispose();
    _detailCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final record = widget.record;
    final onSaved = widget.onSaved;
    final amount = double.parse(_amountCtrl.text);
    final detail = _detailCtrl.text;

    Navigator.of(context).pop();
    await Get.find<RecordController>().updateRecord(
      record.id,
      amount,
      record.categoryId,
      detail,
    );
    onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit record'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '৳ ',
              ),
              validator: (value) => double.tryParse(value ?? '') == null
                  ? 'Enter an amount'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _detailCtrl,
              decoration: const InputDecoration(labelText: 'Category detail'),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter category detail'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Update')),
      ],
    );
  }
}
