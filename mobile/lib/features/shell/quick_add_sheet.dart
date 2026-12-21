import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';

/// The (+) sheet. Each entry opens its form once the module's screens exist.
Future<void> showQuickAddSheet(BuildContext context) {
  final l10n = context.l10n;
  final entries = [
    (Icons.swap_vert_rounded, l10n.quickAddTransaction),
    (Icons.check_circle_outline_rounded, l10n.quickAddTask),
    (Icons.flag_outlined, l10n.quickAddGoal),
    (Icons.auto_awesome_rounded, l10n.aiAssistant),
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
            for (final (icon, label) in entries)
              ListTile(
                leading: Icon(icon, color: NovaBrand.indigo),
                title: Text(label),
                trailing: Text(
                  l10n.comingSoon,
                  style: Theme.of(sheetContext).textTheme.bodySmall!.copyWith(color: sheetContext.nova.textTertiary),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NovaRadius.md)),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
          ],
        ),
      ),
    ),
  );
}
