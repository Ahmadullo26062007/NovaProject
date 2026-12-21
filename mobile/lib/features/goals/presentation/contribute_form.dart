import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_sheets.dart';
import '../../../core/widgets/nova_states.dart';
import '../../money/data/money_models.dart';
import '../../money/data/money_providers.dart';
import '../../money/widgets/money_visuals.dart' show amountValidator;
import '../data/goal_models.dart';
import '../data/goals_providers.dart';
import '../data/goals_repository.dart';

Future<void> showContributeForm(BuildContext context, Goal goal) =>
    showFormSheet<void>(context, builder: (_) => ContributeForm(goal: goal));

/// Moves money from another wallet into the goal's savings wallet (a goal-linked transfer).
class ContributeForm extends ConsumerStatefulWidget {
  const ContributeForm({super.key, required this.goal});

  final Goal goal;

  @override
  ConsumerState<ContributeForm> createState() => _ContributeFormState();
}

class _ContributeFormState extends ConsumerState<ContributeForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  String? _fromId;

  /// Stable per sheet: a retry after a network error cannot move the money twice.
  final _id = const Uuid().v7();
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
    final l10n = context.l10n;
    final amount = AmountInputFormatter.toApi(_amount.text)!;
    try {
      await ref.read(goalsRepositoryProvider).contribute(widget.goal.id, fromWalletId: _fromId!, amount: amount, id: _id);
      invalidateGoals(ref);
      invalidateMoney(ref);
      if (!mounted) return;
      final shown = MoneyFormat.format(Money.parse(amount, widget.goal.currency!), ref.read(localeControllerProvider));
      Navigator.of(context).pop();
      showSnack(context, l10n.contributed(shown));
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
    final goal = widget.goal;
    final sources = (ref.watch(walletsProvider).value?.wallets ?? const <Wallet>[])
        .where((w) => !w.isArchived && w.currency == goal.currency && w.id != goal.walletId)
        .toList();
    if (_fromId == null && sources.isNotEmpty) _fromId = sources.first.id;
    final error = _error;
    final hasField = ['amount', 'from_wallet_id'].any((f) => error?.fieldError(f) != null);

    return FormSheetBody(
      title: l10n.contributeTitle,
      children: [
        Text(goal.title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: NovaSpace.l),
        if (ref.watch(walletsProvider).hasValue && sources.isEmpty)
          NovaBanner(text: l10n.noSourceWallets, tone: NovaBannerTone.info)
        else
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null && !hasField) ...[
                  NovaBanner(text: NovaErrorState.messageFor(context, error)),
                  const SizedBox(height: NovaSpace.l),
                ],
                NovaInput(
                  controller: _amount,
                  label: l10n.amountLabel,
                  kind: NovaInputKind.amount,
                  autofocus: true,
                  suffixText: goal.currency,
                  validator: (v) => amountValidator(l10n, v),
                  errorText: error?.fieldError('amount'),
                ),
                const SizedBox(height: NovaSpace.l),
                DropdownButtonFormField<String>(
                  initialValue: _fromId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.fromWalletLabel, errorText: error?.fieldError('from_wallet_id')),
                  validator: (v) => v == null ? l10n.fieldRequired : null,
                  onChanged: (v) => setState(() => _fromId = v),
                  items: [
                    for (final w in sources)
                      DropdownMenuItem(
                        value: w.id,
                        child: Row(
                          children: [
                            Expanded(child: Text(w.name, overflow: TextOverflow.ellipsis)),
                            Text(MoneyFormat.format(w.balance, locale), style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: NovaSpace.xl),
                NovaButton(label: l10n.contribute, onPressed: _save, loading: _saving, size: NovaButtonSize.lg, expand: true),
              ],
            ),
          ),
      ],
    );
  }
}
