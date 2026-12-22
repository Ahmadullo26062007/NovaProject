import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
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
import '../../../core/sync/sync_engine.dart';

/// Prefill text for an amount field: "150000.50" → "150 000,5".
String amountToInput(Money m) =>
    AmountInputFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: m.amount.toString())).text;

/// New (or edit, when [existing] is given) income / expense / transfer.
Future<void> showTransactionForm(BuildContext context, {Transaction? existing, TxType initialType = TxType.expense}) => showFormSheet<void>(
  context,
  builder: (_) => TransactionForm(existing: existing, initialType: initialType),
);

class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({super.key, this.existing, this.initialType = TxType.expense});

  final Transaction? existing;
  final TxType initialType;

  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  final _form = GlobalKey<FormState>();
  late TxType _type = widget.existing?.type ?? widget.initialType;
  late final _amount = TextEditingController(text: widget.existing == null ? '' : amountToInput(widget.existing!.amount));
  late final _received = TextEditingController(
    text: widget.existing?.transferAmount == null ? '' : amountToInput(widget.existing!.transferAmount!),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late String? _walletId = widget.existing?.walletId;
  late String? _toWalletId = widget.existing?.transferWalletId;
  late String? _categoryId = widget.existing?.categoryId;
  late DateTime _date = widget.existing?.occurredAt.toLocal() ?? clock.now();

  /// Chosen once per form: a double tap or a retried request cannot book twice.
  final _createId = const Uuid().v7();
  bool _saving = false;
  ApiException? _error;

  bool get _editing => widget.existing != null;
  bool get _readOnly => widget.existing?.managedByDebt ?? false;

  @override
  void dispose() {
    _amount.dispose();
    _received.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, _date.hour, _date.minute, _date.second));
    }
  }

  Future<void> _newCategory() async {
    final name = await showDialog<String>(context: context, builder: (_) => const _NewCategoryDialog());
    if (name == null || name.trim().isEmpty) return;
    try {
      final category = await ref.read(moneyRepositoryProvider).createCategory(type: _type.name, name: name);
      ref.invalidate(categoriesProvider);
      if (mounted) setState(() => _categoryId = category.id);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _save(List<Wallet> wallets) async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = TxInput(
      type: _type,
      walletId: _walletId!,
      amount: AmountInputFormatter.toApi(_amount.text)!,
      occurredAt: _date,
      transferWalletId: _toWalletId,
      transferAmount: _needsReceived(wallets) ? AmountInputFormatter.toApi(_received.text) : null,
      categoryId: _categoryId,
      note: _note.text,
    );
    final repo = ref.read(moneyRepositoryProvider);
    try {
      if (_editing) {
        await repo.updateTransaction(widget.existing!.id, input, baseRevision: widget.existing!.revision, before: widget.existing);
      } else {
        await repo.createTransaction(input, id: _createId);
      }
      invalidateMoney(ref);
      if (mounted) Navigator.of(context).pop();
    } on SavedOffline {
      invalidateMoney(ref);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, context.l10n.savedOffline);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kind == ApiErrorKind.conflict && e.details.containsKey('server_record')) {
        // Someone else changed it: show the latest version instead of overwriting.
        invalidateMoney(ref);
        Navigator.of(context).pop();
        showSnack(context, context.l10n.conflictReloaded);
        return;
      }
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await confirmDialog(context, title: l10n.confirmDeleteTitle, message: l10n.confirmDeleteTransaction);
    if (!ok || !mounted) return;
    try {
      await ref.read(moneyRepositoryProvider).deleteTransaction(widget.existing!.id, baseRevision: widget.existing!.revision);
      invalidateMoney(ref);
      if (mounted) {
        Navigator.of(context).pop();
        showSnack(context, l10n.deleted);
      }
    } on SavedOffline {
      invalidateMoney(ref);
      if (mounted) {
        Navigator.of(context).pop();
        showSnack(context, l10n.savedOffline);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  bool _needsReceived(List<Wallet> wallets) {
    if (_type != TxType.transfer || _walletId == null || _toWalletId == null) return false;
    final from = wallets.where((w) => w.id == _walletId).firstOrNull;
    final to = wallets.where((w) => w.id == _toWalletId).firstOrNull;
    return from != null && to != null && from.currency != to.currency;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final walletsAsync = ref.watch(walletsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final locale = ref.watch(localeControllerProvider);

    final wallets = (walletsAsync.value?.wallets ?? const <Wallet>[])
        .where((w) => !w.isArchived || w.id == widget.existing?.walletId || w.id == widget.existing?.transferWalletId)
        .toList();
    if (walletsAsync.hasValue && _walletId == null && wallets.isNotEmpty) _walletId = wallets.first.id;
    final wallet = wallets.where((w) => w.id == _walletId).firstOrNull;
    final toWallet = wallets.where((w) => w.id == _toWalletId).firstOrNull;
    final error = _error;
    final fieldError = <String, String?>{
      for (final f in ['amount', 'wallet_id', 'transfer_wallet_id', 'transfer_amount', 'category_id', 'occurred_at', 'note'])
        f: error?.fieldError(f),
    };

    return FormSheetBody(
      title: _editing ? l10n.editTransaction : l10n.newTransaction,
      actions: [
        if (_editing && !_readOnly)
          IconButton(
            tooltip: l10n.delete,
            icon: Icon(Icons.delete_outline_rounded, color: context.nova.error),
            onPressed: _delete,
          ),
      ],
      children: [
        if (walletsAsync.hasError)
          NovaErrorState(error: walletsAsync.error!, compact: true, onRetry: () => ref.invalidate(walletsProvider))
        else if (walletsAsync.hasValue && wallets.isEmpty)
          NovaBanner(text: l10n.needWalletFirst, tone: NovaBannerTone.info)
        else if (!walletsAsync.hasValue)
          const Center(
            child: Padding(padding: EdgeInsets.all(NovaSpace.xl), child: CircularProgressIndicator()),
          )
        else
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_readOnly) ...[
                  NovaBanner(text: l10n.managedByDebtNote, tone: NovaBannerTone.info),
                  const SizedBox(height: NovaSpace.l),
                ],
                if (error != null && fieldError.values.every((v) => v == null)) ...[
                  NovaBanner(text: NovaErrorState.messageFor(context, error)),
                  const SizedBox(height: NovaSpace.l),
                ],
                SegmentedButton<TxType>(
                  showSelectedIcon: false,
                  segments: [for (final t in TxType.values) ButtonSegment(value: t, label: Text(txTypeLabel(l10n, t)))],
                  selected: {_type},
                  onSelectionChanged: _readOnly
                      ? null
                      : (s) => setState(() {
                          _type = s.first;
                          _categoryId = null; // a category belongs to one type
                        }),
                ),
                const SizedBox(height: NovaSpace.l),
                NovaInput(
                  controller: _amount,
                  label: l10n.amountLabel,
                  kind: NovaInputKind.amount,
                  autofocus: !_editing,
                  enabled: !_readOnly,
                  suffixText: wallet?.currency,
                  validator: (v) => amountValidator(l10n, v),
                  errorText: fieldError['amount'],
                ),
                const SizedBox(height: NovaSpace.l),
                _WalletDropdown(
                  label: _type == TxType.transfer ? l10n.fromWalletLabel : l10n.walletLabel,
                  wallets: wallets,
                  value: _walletId,
                  locale: locale,
                  enabled: !_readOnly,
                  errorText: fieldError['wallet_id'],
                  onChanged: (id) => setState(() => _walletId = id),
                ),
                if (_type == TxType.transfer) ...[
                  const SizedBox(height: NovaSpace.l),
                  _WalletDropdown(
                    label: l10n.toWalletLabel,
                    wallets: wallets,
                    value: _toWalletId,
                    locale: locale,
                    enabled: !_readOnly,
                    errorText: fieldError['transfer_wallet_id'],
                    validator: (id) => id == null ? l10n.fieldRequired : (id == _walletId ? l10n.sameWalletError : null),
                    onChanged: (id) => setState(() => _toWalletId = id),
                  ),
                  if (_needsReceived(wallets)) ...[
                    const SizedBox(height: NovaSpace.l),
                    NovaInput(
                      controller: _received,
                      label: l10n.receivedAmountLabel(toWallet!.currency),
                      kind: NovaInputKind.amount,
                      enabled: !_readOnly,
                      suffixText: toWallet.currency,
                      validator: (v) => amountValidator(l10n, v),
                      errorText: fieldError['transfer_amount'],
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: NovaSpace.l),
                  Text(l10n.categoryLabel, style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: NovaSpace.s),
                  switch (categoriesAsync) {
                    AsyncData(:final value) => _CategoryPicker(
                      categories: value.where((c) => c.type == _type.name && (!c.isArchived || c.id == _categoryId)).toList(),
                      type: _type,
                      selected: _categoryId,
                      enabled: !_readOnly,
                      onSelected: (id) => setState(() => _categoryId = id),
                      onCreate: _newCategory,
                    ),
                    AsyncError(:final error) => NovaErrorState(
                      error: error,
                      compact: true,
                      onRetry: () => ref.invalidate(categoriesProvider),
                    ),
                    _ => const LinearProgressIndicator(),
                  },
                  if (fieldError['category_id'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: NovaSpace.xs),
                      child: Text(fieldError['category_id']!, style: TextStyle(color: context.nova.error)),
                    ),
                ],
                const SizedBox(height: NovaSpace.l),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: Text(l10n.dateLabel),
                  trailing: Text(DateFormat.yMMMd(locale.toLanguageTag()).format(_date)),
                  onTap: _readOnly ? null : _pickDate,
                ),
                NovaInput(
                  controller: _note,
                  label: l10n.noteLabel,
                  kind: NovaInputKind.multiline,
                  enabled: !_readOnly,
                  errorText: fieldError['note'],
                ),
                if (!_readOnly) ...[
                  const SizedBox(height: NovaSpace.xl),
                  NovaButton(label: l10n.save, onPressed: () => _save(wallets), loading: _saving, size: NovaButtonSize.lg, expand: true),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _WalletDropdown extends StatelessWidget {
  const _WalletDropdown({
    required this.label,
    required this.wallets,
    required this.value,
    required this.locale,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
    this.validator,
  });

  final String label;
  final List<Wallet> wallets;
  final String? value;
  final Locale locale;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  final String? errorText;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: wallets.any((w) => w.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorText: errorText),
      validator: validator ?? (v) => v == null ? context.l10n.fieldRequired : null,
      onChanged: enabled ? onChanged : null,
      items: [
        for (final w in wallets)
          DropdownMenuItem(
            value: w.id,
            child: Row(
              children: [
                Icon(walletTypeIcon(w.type), size: 18),
                const SizedBox(width: NovaSpace.s),
                Expanded(child: Text(w.name, overflow: TextOverflow.ellipsis)),
                Text(MoneyFormat.format(w.balance, locale), style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
      ],
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.categories,
    required this.type,
    required this.selected,
    required this.onSelected,
    required this.onCreate,
    this.enabled = true,
  });

  final List<Category> categories;
  final TxType type;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final VoidCallback onCreate;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: NovaSpace.s,
      runSpacing: NovaSpace.s,
      children: [
        for (final c in categories)
          ChoiceChip(
            avatar: Icon(categoryIcon(c.icon), size: 18, color: parseHex(c.color, NovaBrand.indigo)),
            label: Text(c.name),
            selected: c.id == selected,
            onSelected: enabled ? (on) => onSelected(on ? c.id : null) : null,
          ),
        ActionChip(avatar: const Icon(Icons.add_rounded, size: 18), label: Text(l10n.newCategory), onPressed: enabled ? onCreate : null),
      ],
    );
  }
}

/// Owns its text controller, so it is disposed only after the closing animation (disposing it
/// right after `pop` crashed the dialog while it was still fading out).
class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog();

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.newCategory),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        decoration: InputDecoration(labelText: l10n.categoryNameLabel),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(_controller.text), child: Text(l10n.save)),
      ],
    );
  }
}
