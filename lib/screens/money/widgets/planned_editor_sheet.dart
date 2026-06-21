import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/money.dart';
import '../../../models/planned_entry.dart';
import '../../../state/finance_store.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../widgets/select_chip.dart';

/// Bottom sheet to add or edit a planned (upcoming) income or expense — a future
/// obligation the user already knows about (next month's salary, bike service…).
class PlannedEditorSheet extends StatefulWidget {
  const PlannedEditorSheet({super.key, required this.store, this.entry});

  final FinanceStore store;
  final PlannedEntry? entry;

  static Future<void> show(BuildContext context,
      {required FinanceStore store, PlannedEntry? entry}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => PlannedEditorSheet(store: store, entry: entry),
    );
  }

  @override
  State<PlannedEditorSheet> createState() => _PlannedEditorSheetState();
}

class _PlannedEditorSheetState extends State<PlannedEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title =
      TextEditingController(text: widget.entry?.title ?? '');
  late final TextEditingController _amount = TextEditingController(
      text: widget.entry == null ? '' : widget.entry!.amount.toStringAsFixed(0));

  late TxnType _type = widget.entry?.type ?? TxnType.expense;
  late TxnCategory _category =
      widget.entry?.category ?? TxnCategory.ofType(TxnType.expense).first;
  late DateTime _date = widget.entry?.dueDate ?? _defaultNextMonth();

  static DateTime _defaultNextMonth() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month + 1, now.day.clamp(1, 28));
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _setType(TxnType type) {
    setState(() {
      _type = type;
      _category = TxnCategory.ofType(type).first;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final double amount = double.tryParse(_amount.text.trim()) ?? 0;
    final PlannedEntry? existing = widget.entry;
    if (existing == null) {
      widget.store.addPlanned(PlannedEntry(
        id: 'p${DateTime.now().microsecondsSinceEpoch}',
        title: _title.text.trim(),
        amount: amount,
        category: _category,
        dueDate: _date,
      ));
    } else {
      widget.store.updatePlanned(existing.copyWith(
        title: _title.text.trim(),
        amount: amount,
        category: _category,
        dueDate: _date,
      ));
    }
    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 366)),
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double keyboard = MediaQuery.of(context).viewInsets.bottom;
    final bool editing = widget.entry != null;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(editing ? 'Edit plan' : 'Plan something upcoming',
                  style: text.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Flag a future income or expense so next month is clear and the '
                'AI can plan around it.',
                style: text.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                children: <Widget>[
                  Expanded(
                    child: SelectChip(
                      label: 'Expense',
                      icon: Icons.south_west_rounded,
                      color: AppColors.danger,
                      tint: AppColors.dangerTint,
                      selected: _type == TxnType.expense,
                      onTap: () => _setType(TxnType.expense),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: SelectChip(
                      label: 'Income',
                      icon: Icons.north_east_rounded,
                      color: AppColors.success,
                      tint: AppColors.successTint,
                      selected: _type == TxnType.income,
                      onTap: () => _setType(TxnType.income),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              _label('Amount'),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: !editing,
                decoration: _decoration('0', prefix: '₹ '),
                validator: (String? v) {
                  final double? a = double.tryParse((v ?? '').trim());
                  if (a == null || a <= 0) return 'Enter an amount';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              _label('Title'),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: _decoration('e.g. Bike service'),
                validator: (String? v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: AppSpacing.md),

              _label('Category'),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  for (final TxnCategory c in TxnCategory.ofType(_type))
                    SelectChip(
                      label: c.label,
                      icon: c.icon,
                      color: c.color,
                      tint: c.tint,
                      selected: c == _category,
                      onTap: () => setState(() => _category = c),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              _label('Expected date'),
              _PickerButton(
                icon: Icons.event_rounded,
                label: DateFormat('EEE, d MMM').format(_date),
                onTap: _pickDate,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _save,
                child: Text(editing ? 'Save plan' : 'Add to upcoming'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs, left: 2),
        child: Text(s, style: Theme.of(context).textTheme.labelMedium),
      );

  InputDecoration _decoration(String hint, {String? prefix}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c),
        );
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.brand),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.xs),
              Text(label, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
        ),
      ),
    );
  }
}
