import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/money_models.dart';
import '../data/money_providers.dart';
import '../data/money_repository.dart';
import '../widgets/money_visuals.dart';

Future<void> showDebtForm(BuildContext context) => showFormSheet<void>(context, builder: (_) => const DebtForm());

Future<void> showDebtPaymentForm(BuildContext context, Debt debt) =>
    showFormSheet<void>(context, builder: (_) => DebtPaymentForm(debt: debt));

/// Optional wallet: when chosen, the server also books the money movement.
class _OptionalWallet extends ConsumerWidget {
  const _OptionalWallet({required this.value, required this.onChanged, this.currency});

  final String? value;
  final ValueChanged<String?> onChanged;
  final String? currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final wallets = (ref.watch(walletsProvider).value?.wallets ?? const <Wallet>[])
        .where((w) => !w.isArchived && (currency == null || w.currency == currency))
        .toList();
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: '${l10n.walletLabel} (${l10n.optional})', helperText: l10n.debtWalletHint),
      onChanged: onChanged,
      items: [
        DropdownMenuItem(value: null, child: Text(l10n.noWallet)),
        for (final w in wallets) DropdownMenuItem(value: w.id, child: Text('${w.name} · ${w.currency}')),
      ],
    );
  }
}

class DebtForm extends ConsumerStatefulWidget {
  const DebtForm({super.key});

  @override
  ConsumerState<DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<DebtForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DebtDirection _direction = DebtDirection.lent;
  DateTime? _due;
  String? _walletId;
  bool _saving = false;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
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
          .createDebt(
            direction: _direction,
            name: _name.text,
            amount: AmountInputFormatter.toApi(_amount.text)!,
            dueDate: _due,
            walletId: _walletId,
            note: _note.text,
          );
      invalidateMoney(ref);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final error = _error;
    final hasField = ['counterparty_name', 'amount', 'due_date', 'wallet_id'].any((f) => error?.fieldError(f) != null);
    return FormSheetBody(
      title: l10n.newDebt,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && !hasField) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              SegmentedButton<DebtDirection>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: DebtDirection.lent, label: Text(l10n.debtLent)),
                  ButtonSegment(value: DebtDirection.borrowed, label: Text(l10n.debtBorrowed)),
                ],
                selected: {_direction},
                onSelectionChanged: (s) => setState(() => _direction = s.first),
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _name,
                label: l10n.counterpartyLabel,
                autofocus: true,
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
                errorText: error?.fieldError('counterparty_name'),
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _amount,
                label: l10n.amountLabel,
                kind: NovaInputKind.amount,
                validator: (v) => amountValidator(l10n, v),
                errorText: error?.fieldError('amount'),
              ),
              const SizedBox(height: NovaSpace.s),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text('${l10n.dueDateLabel} (${l10n.optional})'),
                trailing: Text(_due == null ? '—' : DateFormat.yMMMd(locale.toLanguageTag()).format(_due!)),
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _due ?? now.add(const Duration(days: 30)),
                    firstDate: DateTime(now.year - 5),
                    lastDate: DateTime(now.year + 10),
                  );
                  if (picked != null) setState(() => _due = picked);
                },
              ),
              _OptionalWallet(value: _walletId, onChanged: (v) => setState(() => _walletId = v)),
              const SizedBox(height: NovaSpace.l),
              NovaInput(controller: _note, label: l10n.noteLabel, kind: NovaInputKind.multiline),
              const SizedBox(height: NovaSpace.xl),
              NovaButton(label: l10n.save, onPressed: _save, loading: _saving, size: NovaButtonSize.lg, expand: true),
            ],
          ),
        ),
      ],
    );
  }
}

class DebtPaymentForm extends ConsumerStatefulWidget {
  const DebtPaymentForm({super.key, required this.debt});

  final Debt debt;

  @override
  ConsumerState<DebtPaymentForm> createState() => _DebtPaymentFormState();
}

class _DebtPaymentFormState extends ConsumerState<DebtPaymentForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  String? _walletId;
  bool _saving = false;
  ApiException? _error;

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
          .addDebtPayment(widget.debt.id, amount: AmountInputFormatter.toApi(_amount.text)!, walletId: _walletId);
      invalidateMoney(ref);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final remaining = widget.debt.remaining;
    final error = _error;
    return FormSheetBody(
      title: '${l10n.recordPayment} · ${widget.debt.counterpartyName}',
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && error.fieldError('amount') == null) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _amount,
                label: l10n.amountLabel,
                hint: l10n.paymentAmountHint(MoneyFormat.format(remaining, locale)),
                kind: NovaInputKind.amount,
                autofocus: true,
                suffixText: remaining.currency,
                validator: (v) => amountValidator(l10n, v),
                errorText: error?.fieldError('amount'),
              ),
              const SizedBox(height: NovaSpace.l),
              _OptionalWallet(value: _walletId, currency: remaining.currency, onChanged: (v) => setState(() => _walletId = v)),
              const SizedBox(height: NovaSpace.xl),
              NovaButton(label: l10n.save, onPressed: _save, loading: _saving, size: NovaButtonSize.lg, expand: true),
            ],
          ),
        ),
      ],
    );
  }
}
