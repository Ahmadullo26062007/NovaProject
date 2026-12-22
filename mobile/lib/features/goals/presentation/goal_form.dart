import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_sheets.dart';
import '../../../core/widgets/nova_states.dart';
import '../../money/data/money_models.dart';
import '../../money/data/money_providers.dart';
import '../../money/presentation/transaction_form.dart' show amountToInput;
import '../../money/presentation/wallet_form.dart' show currencies;
import '../../money/widgets/money_visuals.dart' show amountValidator, parseHex;
import '../../planner/data/planner_models.dart' show dayOnly;
import '../data/goal_models.dart';
import '../data/goals_providers.dart';
import '../data/goals_repository.dart';
import 'goal_visuals.dart';

/// Resolves to the saved goal (null when dismissed).
Future<Goal?> showGoalForm(BuildContext context, {Goal? existing}) =>
    showFormSheet<Goal>(context, builder: (_) => GoalForm(existing: existing));

class GoalForm extends ConsumerStatefulWidget {
  const GoalForm({super.key, this.existing});

  final Goal? existing;

  @override
  ConsumerState<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<GoalForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _description = TextEditingController(text: widget.existing?.description ?? '');
  late final _target = TextEditingController(
    text: widget.existing?.targetAmount == null ? '' : amountToInput(widget.existing!.targetAmount!),
  );
  late GoalType _type = widget.existing?.type ?? GoalType.financial;
  late ProgressMode _mode = widget.existing?.mode ?? ProgressMode.amount;
  late String _currency = widget.existing?.currency ?? 'UZS';
  late String? _walletId = widget.existing?.walletId;
  late int _manual = widget.existing?.manualProgress ?? 0;
  late DateTime? _targetDate = widget.existing?.targetDate;
  late String _color = widget.existing?.color ?? goalPalette.first;

  /// Until the user picks a mode, the type suggests one (financial → amount).
  late bool _modeTouched = widget.existing != null;
  final _createId = const Uuid().v7();
  bool _saving = false;
  ApiException? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = GoalInput(
      title: _title.text,
      type: _type,
      mode: _mode,
      description: _description.text,
      targetAmount: _mode == ProgressMode.amount ? AmountInputFormatter.toApi(_target.text) : null,
      currency: _mode == ProgressMode.amount ? _currency : null,
      walletId: _mode == ProgressMode.amount ? _walletId : null,
      manualProgress: _manual,
      targetDate: _targetDate,
      color: _color,
    );
    final repo = ref.read(goalsRepositoryProvider);
    try {
      final goal = _editing ? await repo.update(widget.existing!.id, input) : await repo.create(input, id: _createId);
      invalidateGoals(ref);
      if (mounted) Navigator.of(context).pop(goal);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final error = _error;
    const fields = [
      'title',
      'description',
      'type',
      'progress_mode',
      'target_amount',
      'currency',
      'wallet_id',
      'manual_progress',
      'target_date',
    ];
    final hasFieldError = fields.any((f) => error?.fieldError(f) != null);
    final wallets = (ref.watch(walletsProvider).value?.wallets ?? const <Wallet>[])
        .where((w) => (!w.isArchived || w.id == _walletId) && w.currency == _currency)
        .toList();
    if (_walletId != null && wallets.isNotEmpty && wallets.every((w) => w.id != _walletId)) _walletId = null;

    return FormSheetBody(
      title: _editing ? l10n.editGoal : l10n.newGoal,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && !hasFieldError) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _title,
                label: l10n.goalTitleLabel,
                autofocus: !_editing,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
                errorText: error?.fieldError('title'),
              ),
              const SizedBox(height: NovaSpace.l),
              Text(l10n.goalTypeLabel, style: text.labelLarge),
              const SizedBox(height: NovaSpace.s),
              Wrap(
                spacing: NovaSpace.s,
                runSpacing: NovaSpace.s,
                children: [
                  for (final t in GoalType.values)
                    ChoiceChip(
                      avatar: Icon(goalTypeIcon(t), size: 18),
                      label: Text(goalTypeLabel(l10n, t)),
                      selected: _type == t,
                      showCheckmark: false,
                      onSelected: (_) => setState(() {
                        _type = t;
                        if (!_modeTouched) _mode = t == GoalType.financial ? ProgressMode.amount : ProgressMode.milestones;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: NovaSpace.l),
              Text(l10n.progressModeLabel, style: text.labelLarge),
              const SizedBox(height: NovaSpace.s),
              SegmentedButton<ProgressMode>(
                showSelectedIcon: false,
                segments: [for (final m in ProgressMode.values) ButtonSegment(value: m, label: Text(modeLabel(l10n, m)))],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() {
                  _mode = s.first;
                  _modeTouched = true;
                }),
              ),
              const SizedBox(height: NovaSpace.l),
              if (_mode == ProgressMode.amount) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: NovaInput(
                        controller: _target,
                        label: l10n.targetAmountLabel,
                        kind: NovaInputKind.amount,
                        validator: (v) => amountValidator(l10n, v),
                        errorText: error?.fieldError('target_amount'),
                      ),
                    ),
                    const SizedBox(width: NovaSpace.m),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _currency,
                        decoration: InputDecoration(labelText: l10n.currencyLabel, errorText: error?.fieldError('currency')),
                        items: [for (final c in currencies) DropdownMenuItem(value: c, child: Text(c))],
                        onChanged: (v) => setState(() {
                          _currency = v ?? _currency;
                          _walletId = null; // the savings wallet must be in the goal's currency
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: NovaSpace.l),
                DropdownButtonFormField<String?>(
                  key: ValueKey(('wallet', _currency)),
                  initialValue: _walletId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${l10n.savingsWalletLabel} (${l10n.optional})',
                    helperText: l10n.savingsWalletHint,
                    errorText: error?.fieldError('wallet_id'),
                  ),
                  onChanged: (v) => setState(() => _walletId = v),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.noWallet)),
                    for (final w in wallets)
                      DropdownMenuItem(
                        value: w.id,
                        child: Text(w.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                ),
                const SizedBox(height: NovaSpace.m),
              ],
              if (_mode == ProgressMode.manual) ...[
                Text(l10n.manualProgressLabel(_manual), style: text.labelLarge),
                Slider(
                  value: _manual.toDouble(),
                  max: 100,
                  divisions: 20,
                  label: '$_manual%',
                  onChanged: (v) => setState(() => _manual = v.round()),
                ),
              ],
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text('${l10n.targetDateLabel} (${l10n.optional})'),
                subtitle: error?.fieldError('target_date') == null
                    ? null
                    : Text(error!.fieldError('target_date')!, style: TextStyle(color: context.nova.error)),
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _targetDate ?? DateTime(now.year, now.month + 6, now.day),
                    firstDate: DateTime(now.year - 1),
                    lastDate: DateTime(now.year + 30),
                  );
                  if (picked != null) setState(() => _targetDate = dayOnly(picked));
                },
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_targetDate == null ? '—' : DateFormat.yMMMd(locale).format(_targetDate!), style: text.labelLarge),
                    if (_targetDate != null)
                      IconButton(
                        tooltip: l10n.clear,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => setState(() => _targetDate = null),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: NovaSpace.s),
              Text(l10n.colorLabel, style: text.labelLarge),
              const SizedBox(height: NovaSpace.s),
              Wrap(
                spacing: NovaSpace.s,
                children: [
                  for (final hex in goalPalette)
                    Semantics(
                      button: true,
                      selected: hex == _color,
                      label: hex,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _color = hex),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: parseHex(hex, NovaBrand.indigo),
                            shape: BoxShape.circle,
                            border: hex == _color ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 2.5) : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _description,
                label: l10n.descriptionLabel,
                kind: NovaInputKind.multiline,
                errorText: error?.fieldError('description'),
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
