import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../goals/presentation/goal_form.dart';
import '../money/presentation/transaction_form.dart';
import '../planner/presentation/task_form.dart';

/// The (+) sheet: quick forms and the AI assistant.
Future<void> showQuickAddSheet(BuildContext context) {
  final l10n = context.l10n;
  // Entries without an action yet show "Coming soon".
  final entries = <(IconData, String, VoidCallback?)>[
    (Icons.swap_vert_rounded, l10n.quickAddTransaction, () => showTransactionForm(context)),
    (Icons.check_circle_outline_rounded, l10n.quickAddTask, () => showTaskForm(context)),
    (Icons.flag_outlined, l10n.quickAddGoal, () => showGoalForm(context)),
    (Icons.local_fire_department_outlined, l10n.habitsTitle, () => context.push(Routes.habits)),
    (Icons.bookmark_outline_rounded, l10n.memoryTitle, () => context.push(Routes.memory)),
    (Icons.auto_awesome_rounded, l10n.aiAssistant, () => context.push(Routes.assistant)),
  ];

  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NovaSpace.l, 0, NovaSpace.l, NovaSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: NovaSpace.s),
              child: Text(l10n.quickAdd, style: Theme.of(sheetContext).textTheme.headlineSmall),
            ),
            for (final (icon, label, action) in entries)
              ListTile(
                leading: Icon(icon, color: NovaBrand.indigo),
                title: Text(label),
                trailing: action != null
                    ? const Icon(Icons.chevron_right_rounded)
                    : Text(
                        l10n.comingSoon,
                        style: Theme.of(sheetContext).textTheme.bodySmall!.copyWith(color: sheetContext.nova.textTertiary),
                      ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NovaRadius.md)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  action?.call();
                },
              ),
          ],
        ),
      ),
    ),
  );
}
