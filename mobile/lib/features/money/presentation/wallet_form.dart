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

const currencies = ['UZS', 'USD', 'EUR', 'RUB'];

Future<void> showWalletForm(BuildContext context, {Wallet? existing, String defaultCurrency = 'UZS'}) => showFormSheet<void>(
  context,
  builder: (_) => WalletForm(existing: existing, defaultCurrency: defaultCurrency),
);

class WalletForm extends ConsumerStatefulWidget {
  const WalletForm({super.key, this.existing, this.defaultCurrency = 'UZS'});

  final Wallet? existing;
  final String defaultCurrency;

  @override
  ConsumerState<WalletForm> createState() => _WalletFormState();
}

class _WalletFormState extends ConsumerState<WalletForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _initial = TextEditingController(text: widget.existing == null ? '' : amountToInput(widget.existing!.initialBalance));
  late WalletType _type = widget.existing?.type ?? WalletType.card;
  late String _currency = widget.existing?.currency ?? widget.defaultCurrency;
  late bool _includeInTotal = widget.existing?.includeInTotal ?? true;
  late bool _archived = widget.existing?.isArchived ?? false;
  bool _saving = false;
  ApiException? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    _initial.dispose();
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
          .saveWallet(
            id: widget.existing?.id,
            name: _name.text,
            type: _type,
            currency: _currency,
            initialBalance: AmountInputFormatter.toApi(_initial.text) ?? '0',
            includeInTotal: _includeInTotal,
            isArchived: _editing ? _archived : null,
          );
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
    final ok = await confirmDialog(context, title: l10n.confirmDeleteTitle, message: widget.existing!.name);
    if (!ok || !mounted) return;
    final repo = ref.read(moneyRepositoryProvider);
    try {
      await repo.deleteWallet(widget.existing!.id);
    } on ApiException catch (e) {
      if (!mounted) return;
      // A wallet with history can only be archived (409, details.suggestion = archive).
      if (e.kind == ApiErrorKind.conflict && e.details['suggestion'] == 'archive') {
        final archive = await confirmDialog(context, title: l10n.archive, message: l10n.walletHasTransactions, confirmLabel: l10n.archive);
        if (!archive || !mounted) return;
        final w = widget.existing!;
        try {
          await repo.saveWallet(id: w.id, name: w.name, type: w.type, isArchived: true);
        } on ApiException catch (e) {
          if (mounted) setState(() => _error = e);
          return;
        }
      } else {
        setState(() => _error = e);
        return;
      }
    }
    invalidateMoney(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    final fieldErrors = ['name', 'type', 'currency', 'initial_balance'].map((f) => error?.fieldError(f)).nonNulls;
    return FormSheetBody(
      title: _editing ? l10n.editWallet : l10n.newWallet,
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
              if (error != null && fieldErrors.isEmpty) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _name,
                label: l10n.walletNameLabel,
                autofocus: !_editing,
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
                errorText: error?.fieldError('name'),
              ),
              const SizedBox(height: NovaSpace.l),
              Text(l10n.walletTypeLabel, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: NovaSpace.s),
              Wrap(
                spacing: NovaSpace.s,
                runSpacing: NovaSpace.s,
                children: [
                  for (final t in WalletType.values)
                    ChoiceChip(
                      avatar: Icon(walletTypeIcon(t), size: 18),
                      label: Text(walletTypeLabel(l10n, t)),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: InputDecoration(labelText: l10n.currencyLabel, errorText: error?.fieldError('currency')),
                items: [for (final c in currencies) DropdownMenuItem(value: c, child: Text(c))],
                // The server refuses changing the currency of a wallet with history.
                onChanged: (v) => setState(() => _currency = v ?? _currency),
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _initial,
                label: l10n.initialBalanceLabel,
                kind: NovaInputKind.amount,
                suffixText: _currency,
                errorText: error?.fieldError('initial_balance'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.includeInTotalLabel),
                value: _includeInTotal,
                onChanged: (v) => setState(() => _includeInTotal = v),
              ),
              if (_editing)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.archivedLabel),
                  value: _archived,
                  onChanged: (v) => setState(() => _archived = v),
                ),
              const SizedBox(height: NovaSpace.l),
              NovaButton(label: l10n.save, onPressed: _save, loading: _saving, size: NovaButtonSize.lg, expand: true),
            ],
          ),
        ),
      ],
    );
  }
}
