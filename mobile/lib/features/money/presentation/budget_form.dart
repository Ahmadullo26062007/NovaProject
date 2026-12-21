import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/money_models.dart';
import '../data/money_providers.dart';
import '../data/money_repository.dart';
import '../widgets/money_visuals.dart';
import 'transaction_form.dart';

Future<void> showBudgetForm(BuildContext context, {Budget? existing}) =>
    showFormSheet<void>(context, builder: (_) => BudgetForm(existing: existing));

class BudgetForm extends ConsumerStatefulWidget {
  const BudgetForm({super.key, this.existing});

  final Budget? existing;

  @override
  ConsumerState<BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<BudgetForm> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: widget.existing == null ? '' : amountToInput(widget.existing!.amount));
  late String? _categoryId = widget.existing?.categoryId;
  bool _saving = false;
  ApiException? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(moneyRepositoryProvider)
          .saveBudget(id: widget.existing?.id, categoryId: _categoryId, amount: AmountInputFormatter.toApi(_amount.text)!);
      invalidateMoney(ref);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    if (!await confirmDialog(context, title: l10n.confirmDeleteTitle, message: l10n.editBudget) || !mounted) return;
    try {
      await ref.read(moneyRepositoryProvider).deleteBudget(widget.existing!.id);
      invalidateMoney(ref);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    final categories = (ref.watch(categoriesProvider).value ?? const <Category>[])
        .where((c) => c.type == 'expense' && !c.isArchived)
        .toList();
    return FormSheetBody(
      title: _editing ? l10n.editBudget : l10n.newBudget,
      actions: [
        if (_editing)
          IconButton(
            tooltip: l10n.delete,
            icon: Icon(Icons.delete_outline_rounded, color: context.nova.error),
            onPressed: _delete,
          ),
      ],
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && error.fieldError('amount') == null && error.fieldError('category_id') == null) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              DropdownButtonFormField<String?>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.categoryLabel, errorText: error?.fieldError('category_id')),
                // The category of an existing budget is fixed (the server keys budgets by it).
                onChanged: _editing ? null : (v) => setState(() => _categoryId = v),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.budgetAllSpending)),
                  for (final c in categories)
                    DropdownMenuItem(
                      value: c.id,
                      child: Row(
                        children: [
                          Icon(categoryIcon(c.icon), size: 18, color: parseHex(c.color, NovaBrand.indigo)),
                          const SizedBox(width: NovaSpace.s),
                          Text(c.name),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _amount,
                label: l10n.monthlyLimitLabel,
                kind: NovaInputKind.amount,
                autofocus: !_editing,
                validator: (v) => amountValidator(l10n, v),
                errorText: error?.fieldError('amount'),
              ),
              const SizedBox(height: NovaSpace.xl),
              NovaButton(label: l10n.save, onPressed: _save, loading: _saving, size: NovaButtonSize.lg, expand: true),
            ],
          ),
        ),
      ],
    );
  }
}
