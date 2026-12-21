import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/nova_colors.dart';
import '../theme/nova_tokens.dart';

/// Destructive confirmation (delete, archive). Resolves to false when dismissed.
Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String? confirmLabel}) async {
  final l10n = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.nova.error),
          onPressed: () => Navigator.of(c).pop(true),
          child: Text(confirmLabel ?? l10n.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showSnack(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Bottom-sheet frame for forms: title, scrollable body, keyboard-aware.
Future<T?> showFormSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: builder(c),
  ),
);

class FormSheetBody extends StatelessWidget {
  const FormSheetBody({super.key, required this.title, required this.children, this.actions = const []});

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(NovaSpace.screen, 0, NovaSpace.screen, NovaSpace.screen),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
              ...actions,
            ],
          ),
          const SizedBox(height: NovaSpace.l),
          ...children,
        ],
      ),
    );
  }
}
