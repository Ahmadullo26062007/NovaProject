import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_states.dart';
import '../dashboard_controller.dart';
import '../data/dashboard.dart';

/// Keys that have no screen yet stay out of the editor but keep their setting.
const unavailableWidgets = <String>{};

String widgetLabel(AppLocalizations l10n, String key) => switch (key) {
  'balance' => l10n.widgetBalance,
  'month_summary' => l10n.widgetMonthSummary,
  'today_tasks' => l10n.widgetTodayTasks,
  'upcoming_payments' => l10n.widgetUpcomingPayments,
  'goals' => l10n.widgetGoals,
  'habits' => l10n.widgetHabits,
  'insights' => l10n.widgetInsights,
  _ => key,
};

Future<void> showCustomizeSheet(BuildContext context, List<WidgetSetting> widgets) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => CustomizeSheet(widgets: widgets),
);

class CustomizeSheet extends ConsumerStatefulWidget {
  const CustomizeSheet({super.key, required this.widgets});

  final List<WidgetSetting> widgets;

  @override
  ConsumerState<CustomizeSheet> createState() => _CustomizeSheetState();
}

class _CustomizeSheetState extends ConsumerState<CustomizeSheet> {
  late final List<WidgetSetting> _items = [...widget.widgets.where((w) => !unavailableWidgets.contains(w.key))];
  bool _saving = false;
  ApiException? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    // Editable blocks get orders 1..n in the new sequence; hidden-from-editor ones go last unchanged.
    final hidden = widget.widgets.where((w) => unavailableWidgets.contains(w.key)).toList();
    final result = [
      for (final (i, w) in _items.indexed) w.copyWith(order: i + 1),
      for (final (i, w) in hidden.indexed) w.copyWith(order: _items.length + i + 1),
    ];
    try {
      await ref.read(dashboardProvider.notifier).saveWidgets(result);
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
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NovaSpace.screen, 0, NovaSpace.screen, NovaSpace.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.customizeDashboard, style: text.headlineSmall),
            const SizedBox(height: NovaSpace.xs),
            Text(l10n.customizeHint, style: text.bodyMedium!.copyWith(color: context.nova.textSecondary)),
            const SizedBox(height: NovaSpace.l),
            if (_error != null) ...[NovaBanner(text: NovaErrorState.messageFor(context, _error!)), const SizedBox(height: NovaSpace.m)],
            Flexible(
              child: ReorderableListView(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) => setState(() => _items.insert(to, _items.removeAt(from))),
                children: [
                  for (final (i, w) in _items.indexed)
                    ListTile(
                      key: ValueKey(w.key),
                      contentPadding: EdgeInsets.zero,
                      leading: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_indicator_rounded)),
                      title: Text(widgetLabel(l10n, w.key)),
                      trailing: Switch(
                        value: w.visible,
                        onChanged: (v) => setState(() => _items[i] = w.copyWith(visible: v)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: NovaSpace.l),
            NovaButton(label: l10n.save, onPressed: _save, loading: _saving, expand: true),
          ],
        ),
      ),
    );
  }
}
