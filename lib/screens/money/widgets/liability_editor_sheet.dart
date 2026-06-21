import 'package:flutter/material.dart';

import '../../../models/liability.dart';
import '../../../state/finance_store.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../widgets/select_chip.dart';

/// Bottom sheet to add or edit a liability (loan / credit card).
class LiabilityEditorSheet extends StatefulWidget {
  const LiabilityEditorSheet({super.key, required this.store, this.liability});

  final FinanceStore store;
  final Liability? liability;

  static Future<void> show(
    BuildContext context, {
    required FinanceStore store,
    Liability? liability,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => LiabilityEditorSheet(store: store, liability: liability),
    );
  }

  @override
  State<LiabilityEditorSheet> createState() => _LiabilityEditorSheetState();
}

class _LiabilityEditorSheetState extends State<LiabilityEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _balance;
  late final TextEditingController _emi;
  late final TextEditingController _rate;
  late final TextEditingController _dueDay;
  late final TextEditingController _term;
  late final TextEditingController _paidMonths;

  late LiabilityType _type;

  bool get _isEditing => widget.liability != null;

  @override
  void initState() {
    super.initState();
    final Liability? l = widget.liability;
    _name = TextEditingController(text: l?.name ?? '');
    _balance = TextEditingController(text: l?.balance.toStringAsFixed(0) ?? '');
    _emi = TextEditingController(text: l?.emiAmount.toStringAsFixed(0) ?? '');
    _rate = TextEditingController(text: l?.interestRate.toString() ?? '');
    _dueDay = TextEditingController(text: l?.dueDay.toString() ?? '1');
    _term = TextEditingController(text: _formatYears(l?.termYears));
    _paidMonths = TextEditingController(text: l?.paidMonths?.toString() ?? '');
    _type = l?.type ?? LiabilityType.creditCard;
  }

  /// Tenure in years without a trailing ".0" (e.g. 5, 2.5), empty if unset.
  static String _formatYears(double? years) {
    if (years == null) return '';
    return years == years.roundToDouble()
        ? years.toStringAsFixed(0)
        : years.toString();
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _emi.dispose();
    _rate.dispose();
    _dueDay.dispose();
    _term.dispose();
    _paidMonths.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final Liability draft = Liability(
      id: widget.liability?.id ?? 'l${DateTime.now().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      type: _type,
      balance: double.tryParse(_balance.text.trim()) ?? 0,
      emiAmount: double.tryParse(_emi.text.trim()) ?? 0,
      interestRate: double.tryParse(_rate.text.trim()) ?? 0,
      dueDay: (int.tryParse(_dueDay.text.trim()) ?? 1).clamp(1, 28),
      principal: widget.liability?.principal,
      termMonths: _parseTermMonths(),
      paidMonths: _parsePaidMonths(),
    );
    if (_isEditing) {
      widget.store.updateLiability(draft);
    } else {
      widget.store.addLiability(draft);
    }
    Navigator.of(context).pop();
  }

  /// Reads the tenure (entered in years) and converts to whole months. Returns
  /// null when left blank or invalid so the field stays optional.
  int? _parseTermMonths() {
    final double? years = double.tryParse(_term.text.trim());
    if (years == null || years <= 0) return null;
    return (years * 12).round();
  }

  /// EMIs already paid before adding the loan. Capped at the tenure when known,
  /// null when blank/invalid so the field stays optional.
  int? _parsePaidMonths() {
    final int? paid = int.tryParse(_paidMonths.text.trim());
    if (paid == null || paid <= 0) return null;
    final int? term = _parseTermMonths();
    return term == null ? paid : paid.clamp(0, term);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double keyboard = MediaQuery.of(context).viewInsets.bottom;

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
              Row(
                children: <Widget>[
                  Text(_isEditing ? 'Edit liability' : 'New liability',
                      style: text.titleLarge),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: () {
                        widget.store.deleteLiability(widget.liability!.id);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.danger),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              _label('Type'),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  for (final LiabilityType t in LiabilityType.values)
                    SelectChip(
                      label: t.label,
                      icon: t.icon,
                      selected: t == _type,
                      onTap: () => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              _label('Name'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _decoration('e.g. Visa Platinum'),
                validator: (String? v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: _numberField(
                        'Balance', _balance, prefix: '₹ ', required: true),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _numberField('Monthly EMI', _emi,
                        prefix: '₹ ', required: true),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: _numberField('Interest %', _rate),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _numberField('Tenure (years)', _term),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: _numberField('Due day (1-28)', _dueDay),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _numberField('Months already paid', _paidMonths),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _save,
                child: Text(_isEditing ? 'Save changes' : 'Add liability'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberField(String label, TextEditingController c,
      {String? prefix, bool required = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _label(label),
        TextFormField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _decoration('0', prefix: prefix),
          validator: required
              ? (String? v) {
                  final double? a = double.tryParse((v ?? '').trim());
                  if (a == null || a < 0) return 'Required';
                  return null;
                }
              : null,
        ),
      ],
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
