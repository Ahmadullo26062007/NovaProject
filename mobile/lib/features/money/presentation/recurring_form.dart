import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_states.dart';
import '../../home/dashboard_controller.dart';
import '../data/money_models.dart';
import '../data/money_providers.dart';
import '../data/recurring.dart';
import '../widgets/money_visuals.dart';
import 'transaction_form.dart';

Future<void> showRecurringForm(BuildContext context, {RecurringRule? existing}) =>
    showFormSheet<void>(context, builder: (_) => RecurringForm(existing: existing));

String recurringFrequencyLabel(AppLocalizations l10n, RecurringFrequency f) => switch (f) {
  RecurringFrequency.daily => l10n.recurringDaily,
  RecurringFrequency.weekly => l10n.recurringWeekly,
  RecurringFrequency.monthly => l10n.recurringMonthly,
  RecurringFrequency.yearly => l10n.recurringYearly,
};

class RecurringForm extends ConsumerStatefulWidget {
  const RecurringForm({super.key, this.existing});

  final RecurringRule? existing;

  @override
  ConsumerState<RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends ConsumerState<RecurringForm> {
  final _form = GlobalKey<FormState>();
  late final RecurringRule? _rule = widget.existing;
  late String _type = _rule?.type ?? 'expense';
  late final _amount = TextEditingController(text: _rule == null ? '' : amountToInput(_rule.amount));
  late final _note = TextEditingController(text: _rule?.note);
  late String? _walletId = _rule?.walletId;
  late String? _categoryId = _rule?.categoryId;
  late RecurringFrequency _frequency = _rule?.frequency ?? RecurringFrequency.monthly;
  late DateTime _startsOn = _rule?.startsOn ?? DateUtils.dateOnly(clock.now());
  late DateTime? _endsOn = _rule?.endsOn;
  late bool _autoCreate = _rule?.autoCreate ?? true;
  bool _saving = false;
  ApiException? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial, {DateTime? first}) =>
      showDatePicker(context: context, initialDate: initial, firstDate: first ?? DateTime(2020), lastDate: DateTime(clock.now().year + 10));

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = RecurringInput(
      type: _type,
      walletId: _walletId!,
      categoryId: _categoryId,
      amount: AmountInputFormatter.toApi(_amount.text)!,
      note: _note.text,
      frequency: _frequency,
      startsOn: _startsOn,
      endsOn: _endsOn,
      autoCreate: _autoCreate,
    );
    try {
      final repo = ref.read(recurringRepositoryProvider);
      _rule == null ? await repo.create(input) : await repo.update(_rule.id, input);
      ref
        ..invalidate(recurringProvider)
        ..invalidate(dashboardProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    if (!await confirmDialog(context, title: l10n.confirmDeleteTitle, message: l10n.recurringDeleteBody) || !mounted) return;
    try {
      await ref.read(recurringRepositoryProvider).delete(_rule!.id);
      ref.invalidate(recurringProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final error = _error;
    final wallets = (ref.watch(walletsProvider).value?.wallets ?? const <Wallet>[])
        .where((w) => !w.isArchived || w.id == _walletId)
        .toList();
    final categories = (ref.watch(categoriesProvider).value ?? const <Category>[])
        .where((c) => c.type == _type && (!c.isArchived || c.id == _categoryId))
        .toList();
    final known = {'type', 'amount', 'wallet_id', 'category_id', 'starts_on', 'ends_on', 'note'};

    return FormSheetBody(
      title: _rule == null ? l10n.recurringNew : l10n.recurringEdit,
      actions: [
        if (_rule != null)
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
              if (error != null && !error.fields.keys.any(known.contains)) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'expense', label: Text(l10n.typeExpense)),
                  ButtonSegment(value: 'income', label: Text(l10n.typeIncome)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() {
                  _type = s.first;
                  _categoryId = null;
                }),
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _amount,
                label: l10n.amountLabel,
                kind: NovaInputKind.amount,
                autofocus: _rule == null,
                validator: (v) => amountValidator(l10n, v),
                errorText: error?.fieldError('amount'),
              ),
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<String>(
                initialValue: _walletId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.walletLabel, errorText: error?.fieldError('wallet_id')),
                validator: (v) => v == null ? l10n.fieldRequired : null,
                items: [for (final w in wallets) DropdownMenuItem(value: w.id, child: Text('${w.name} · ${w.balance.currency}'))],
                onChanged: (v) => setState(() => _walletId = v),
              ),
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<String?>(
                key: ValueKey(_type),
                initialValue: _categoryId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.categoryLabel, errorText: error?.fieldError('category_id')),
                items: [
                  const DropdownMenuItem(value: null, child: Text('—')),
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
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<RecurringFrequency>(
                initialValue: _frequency,
                decoration: InputDecoration(labelText: l10n.recurringFrequency),
                items: [
                  for (final f in RecurringFrequency.values) DropdownMenuItem(value: f, child: Text(recurringFrequencyLabel(l10n, f))),
                ],
                onChanged: (v) => setState(() => _frequency = v ?? _frequency),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(l10n.recurringStarts),
                subtitle: error?.fieldError('starts_on') == null
                    ? null
                    : Text(error!.fieldError('starts_on')!, style: TextStyle(color: context.nova.error)),
                trailing: Text(DateFormat.yMMMd(locale).format(_startsOn)),
                onTap: () async {
                  final d = await _pick(_startsOn);
                  if (d != null) setState(() => _startsOn = d);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_busy_outlined),
                title: Text(l10n.recurringEnds),
                subtitle: error?.fieldError('ends_on') == null
                    ? null
                    : Text(error!.fieldError('ends_on')!, style: TextStyle(color: context.nova.error)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_endsOn == null ? l10n.recurringNoEnd : DateFormat.yMMMd(locale).format(_endsOn!)),
                    if (_endsOn != null)
                      IconButton(
                        tooltip: l10n.recurringNoEnd,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _endsOn = null),
                      ),
                  ],
                ),
                onTap: () async {
                  final d = await _pick(_endsOn ?? _startsOn, first: _startsOn);
                  if (d != null) setState(() => _endsOn = d);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.recurringAuto),
                subtitle: Text(l10n.recurringAutoHint),
                value: _autoCreate,
                onChanged: (v) => setState(() => _autoCreate = v),
              ),
              NovaInput(controller: _note, label: l10n.noteLabel, errorText: error?.fieldError('note')),
              const SizedBox(height: NovaSpace.xl),
              NovaButton(label: l10n.save, onPressed: _save, loading: _saving, size: NovaButtonSize.lg, expand: true),
            ],
          ),
        ),
      ],
    );
  }
}
