import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_sheets.dart';
import '../../../core/widgets/nova_states.dart';
import '../../goals/data/goals_providers.dart';
import '../../money/data/money_providers.dart';
import '../../money/widgets/money_visuals.dart' show amountValidator;
import '../../planner/data/planner_providers.dart';
import '../data/assistant_models.dart';
import '../data/assistant_repository.dart';

/// AI Action Card (docs/DESIGN_SYSTEM.md): what the assistant prepared, and the only place
/// where it is carried out — the server runs the change only after "Confirm".
class ActionCard extends ConsumerStatefulWidget {
  const ActionCard({super.key, required this.action, required this.onChanged});

  final PendingAction action;
  final ValueChanged<PendingAction> onChanged;

  @override
  ConsumerState<ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends ConsumerState<ActionCard> {
  /// User's edit of the one editable field (amount or title), sent as payload_overrides.
  String? _edited;
  bool _confirming = false;
  bool _rejecting = false;
  ApiException? _error;

  bool get _busy => _confirming || _rejecting;

  Future<void> _decide({required bool confirm}) async {
    if (_busy) return;
    setState(() {
      _error = null;
      confirm ? _confirming = true : _rejecting = true;
    });
    final repo = ref.read(assistantRepositoryProvider);
    final action = widget.action;
    try {
      final field = action.tool.editableField;
      final updated = confirm
          ? await repo.confirm(action.id, overrides: {if (field != null && _edited != null) field: _edited})
          : await repo.reject(action.id);
      if (updated.status == ActionStatus.executed) _refreshModules(updated.tool);
      widget.onChanged(updated);
    } on ApiException catch (e) {
      // 409 (already decided) / 410 (expired): show the server's current state instead of an error.
      if (e.kind == ApiErrorKind.conflict || e.statusCode == 410) {
        try {
          widget.onChanged(await repo.action(action.id));
          return;
        } on ApiException {
          // fall through to the error banner
        }
      }
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() {
          _confirming = false;
          _rejecting = false;
        });
      }
    }
  }

  void _refreshModules(ActionTool tool) {
    switch (tool) {
      case ActionTool.createTransaction:
        invalidateMoney(ref);
      case ActionTool.createTask || ActionTool.completeTask:
        invalidatePlanner(ref);
      case ActionTool.contributeToGoal:
        invalidateGoals(ref);
        invalidateMoney(ref);
      case ActionTool.unknown:
        break;
    }
  }

  Future<void> _edit() async {
    final action = widget.action;
    final value = await showFormSheet<String>(
      context,
      builder: (_) => _EditSheet(tool: action.tool, initial: _edited ?? action.editableValue ?? ''),
    );
    if (value != null && mounted) setState(() => _edited = value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final action = widget.action;
    final pending = action.isPending;
    final error = _error;
    final fieldError = action.tool.editableField == null ? null : error?.fieldError(action.tool.editableField!);

    final (IconData icon, String label) = switch (action.tool) {
      ActionTool.createTransaction => (Icons.swap_vert_rounded, l10n.actionToolTransaction),
      ActionTool.createTask => (Icons.add_task_rounded, l10n.actionToolTask),
      ActionTool.completeTask => (Icons.task_alt_rounded, l10n.actionToolCompleteTask),
      ActionTool.contributeToGoal => (Icons.savings_outlined, l10n.actionToolContribute),
      ActionTool.unknown => (Icons.auto_awesome_rounded, l10n.actionToolOther),
    };

    return Semantics(
      container: true,
      label: '$label. ${action.summary}',
      child: AnimatedContainer(
        duration: NovaMotion.base,
        padding: const EdgeInsets.all(NovaSpace.l),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(NovaRadius.lg),
          border: Border.all(color: pending ? NovaBrand.violet.withValues(alpha: 0.45) : c.border, width: pending ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: pending ? NovaBrand.aurora : null,
                    color: pending ? null : c.textTertiary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: pending ? Colors.white : c.textSecondary),
                ),
                const SizedBox(width: NovaSpace.m),
                Expanded(child: Text(label, style: text.titleSmall)),
                _StatusChip(status: action.status),
              ],
            ),
            const SizedBox(height: NovaSpace.m),
            Text(
              action.summary,
              style: text.bodyMedium!.copyWith(
                color: pending ? null : c.textSecondary,
                decoration: action.status == ActionStatus.rejected ? TextDecoration.lineThrough : null,
              ),
            ),
            if (_edited != null && pending) ...[
              const SizedBox(height: NovaSpace.s),
              Row(
                children: [
                  const Icon(Icons.edit_outlined, size: 16, color: NovaBrand.indigo),
                  const SizedBox(width: NovaSpace.xs),
                  Expanded(
                    child: Text(
                      action.tool.editableField == 'amount'
                          ? '${l10n.amountLabel}: ${amountForInput(_edited!)}'
                          : '${l10n.taskTitleLabel}: $_edited',
                      style: text.bodySmall!.copyWith(color: NovaBrand.indigo),
                    ),
                  ),
                ],
              ),
            ],
            if (error != null && pending) ...[
              const SizedBox(height: NovaSpace.m),
              NovaBanner(text: fieldError ?? NovaErrorState.messageFor(context, error)),
            ],
            if (pending) ...[
              const SizedBox(height: NovaSpace.l),
              Row(
                children: [
                  NovaButton(
                    label: l10n.actionReject,
                    variant: NovaButtonVariant.ghost,
                    size: NovaButtonSize.sm,
                    loading: _rejecting,
                    onPressed: _confirming ? null : () => _decide(confirm: false),
                  ),
                  const Spacer(),
                  if (action.tool.editableField != null)
                    IconButton(tooltip: l10n.actionEditTitle, icon: const Icon(Icons.edit_outlined), onPressed: _busy ? null : _edit),
                  const SizedBox(width: NovaSpace.xs),
                  NovaButton(
                    label: l10n.actionConfirm,
                    variant: NovaButtonVariant.aurora,
                    size: NovaButtonSize.sm,
                    icon: Icons.check_rounded,
                    loading: _confirming,
                    onPressed: _rejecting ? null : () => _decide(confirm: true),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ActionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final (String label, Color color, IconData? icon) = switch (status) {
      ActionStatus.pending => (l10n.actionNeedsConfirm, NovaBrand.violet, null),
      ActionStatus.executed => (l10n.actionExecuted, c.success, Icons.check_rounded),
      ActionStatus.rejected => (l10n.actionRejected, c.textTertiary, Icons.close_rounded),
      ActionStatus.expired => (l10n.actionExpired, c.textTertiary, Icons.schedule_rounded),
      ActionStatus.failed => (l10n.actionFailed, c.error, Icons.error_outline_rounded),
    };
    if (status == ActionStatus.pending) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(NovaRadius.full)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 2)],
          Text(label, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// "150000.00" → "150 000" — as the amount field shows it.
String amountForInput(String api) {
  final trimmed = api.contains('.') ? api.replaceFirst(RegExp(r'\.?0+$'), '') : api;
  return AmountInputFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: trimmed)).text;
}

/// Edits the amount (money tools) or the title (new task); the server re-validates on confirm.
class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.tool, required this.initial});

  final ActionTool tool;
  final String initial;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  final _form = GlobalKey<FormState>();
  late final bool _amount = widget.tool.editableField == 'amount';
  late final _controller = TextEditingController(text: _amount ? amountForInput(widget.initial) : widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(_amount ? AmountInputFormatter.toApi(_controller.text) : _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSheetBody(
      title: l10n.actionEditTitle,
      children: [
        Form(
          key: _form,
          child: NovaInput(
            controller: _controller,
            label: _amount ? l10n.amountLabel : l10n.taskTitleLabel,
            kind: _amount ? NovaInputKind.amount : NovaInputKind.text,
            autofocus: true,
            validator: (v) => _amount ? amountValidator(l10n, v) : ((v ?? '').trim().isEmpty ? l10n.fieldRequired : null),
            onSubmitted: (_) => _save(),
          ),
        ),
        const SizedBox(height: NovaSpace.xl),
        NovaButton(label: l10n.save, onPressed: _save, size: NovaButtonSize.lg, expand: true),
      ],
    );
  }
}
