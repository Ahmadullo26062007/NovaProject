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
import '../data/planner_models.dart';
import '../data/planner_providers.dart';
import '../data/planner_repository.dart';
import '../../../core/sync/sync_engine.dart';

String priorityLabel(AppLocalizations l10n, TaskPriority p) => switch (p) {
  TaskPriority.low => l10n.priorityLow,
  TaskPriority.medium => l10n.priorityMedium,
  TaskPriority.high => l10n.priorityHigh,
  TaskPriority.urgent => l10n.priorityUrgent,
};

Color priorityColor(BuildContext context, TaskPriority p) => switch (p) {
  TaskPriority.urgent => context.nova.error,
  TaskPriority.high => context.nova.warning,
  TaskPriority.medium => NovaBrand.indigo,
  TaskPriority.low => context.nova.textTertiary,
};

/// Reminder offsets offered in the form (before the task's time).
enum ReminderOption {
  none(null),
  atTime(Duration.zero),
  min10(Duration(minutes: 10)),
  hour1(Duration(hours: 1)),
  day1(Duration(days: 1));

  const ReminderOption(this.before);

  final Duration? before;

  String label(AppLocalizations l10n) => switch (this) {
    none => l10n.reminderNone,
    atTime => l10n.reminderAtTime,
    min10 => l10n.reminder10m,
    hour1 => l10n.reminder1h,
    day1 => l10n.reminder1d,
  };
}

Future<void> showTaskForm(BuildContext context, {Task? existing, DateTime? initialDate, String? goalId}) => showFormSheet<void>(
  context,
  builder: (_) => TaskForm(existing: existing, initialDate: initialDate, goalId: goalId),
);

/// "Only this one / the whole series" — null when dismissed.
Future<EditScope?> askScope(BuildContext context, String message) {
  final l10n = context.l10n;
  return showDialog<EditScope>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text(l10n.scopeTitle),
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(NovaSpace.xl, 0, NovaSpace.xl, NovaSpace.s), child: Text(message)),
        SimpleDialogOption(onPressed: () => Navigator.of(c).pop(EditScope.single), child: Text(l10n.scopeSingle)),
        SimpleDialogOption(onPressed: () => Navigator.of(c).pop(EditScope.series), child: Text(l10n.scopeSeries)),
      ],
    ),
  );
}

class TaskForm extends ConsumerStatefulWidget {
  const TaskForm({super.key, this.existing, this.initialDate, this.goalId});

  final Task? existing;
  final DateTime? initialDate;

  /// Preselected goal for a new task (from a goal's page).
  final String? goalId;

  @override
  ConsumerState<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<TaskForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _description = TextEditingController(text: widget.existing?.description ?? '');
  late TaskPriority _priority = widget.existing?.priority ?? TaskPriority.medium;
  late DateTime? _date = widget.existing != null ? widget.existing!.day : (widget.initialDate ?? dayOnly(DateTime.now()));
  late ({int hour, int minute})? _time = switch (widget.existing?.time) {
    final DateTime t => (hour: t.hour, minute: t.minute),
    null => null,
  };
  late Repeat _repeat = Repeat.parse(widget.existing?.recurrenceRule);
  late String? _goalId = widget.existing?.goalId ?? widget.goalId;
  ReminderOption _reminder = ReminderOption.none;

  /// Scheduled reminders of the task being edited.
  List<Reminder> _existingReminders = const [];

  final _createId = const Uuid().v7();
  bool _saving = false;
  ApiException? _error;

  bool get _editing => widget.existing != null;
  bool get _isOccurrence => widget.existing?.isOccurrence ?? false;

  @override
  void initState() {
    super.initState();
    if (_editing) _loadReminders();
  }

  Future<void> _loadReminders() async {
    try {
      final list = await ref.read(plannerRepositoryProvider).reminders(widget.existing!.id);
      if (!mounted) return;
      final due = widget.existing!.time;
      setState(() {
        _existingReminders = list;
        if (list.length == 1 && due != null) {
          final before = due.difference(list.single.remindAt);
          _reminder = ReminderOption.values.firstWhere((o) => o.before == before, orElse: () => ReminderOption.none);
        }
      });
    } on ApiException {
      // The form still works; the reminder row just starts at "none".
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  TaskInput _input() => TaskInput(
    title: _title.text,
    description: _description.text,
    priority: _priority,
    date: _date,
    time: _date == null ? null : _time,
    goalId: _goalId,
    recurrenceRule: _date == null ? null : _repeat.toRule(_date!),
    sendRule: !_isOccurrence,
  );

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final l10n = context.l10n;
    var scope = EditScope.single;
    if (_editing && widget.existing!.isRecurring) {
      final picked = await askScope(context, l10n.scopeEditMessage);
      if (picked == null || !mounted) return;
      scope = picked;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(plannerRepositoryProvider);
    final input = _input();
    try {
      final task = _editing
          ? await repo.updateTask(
              widget.existing!.id,
              input,
              baseRevision: widget.existing!.revision,
              scope: scope,
              before: widget.existing,
            )
          : await repo.createTask(input, id: _createId);
      final reminderOk = await _syncReminder(task, input.dueAt);
      invalidatePlanner(ref);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (!reminderOk) showSnack(context, l10n.reminderFailed);
    } on SavedOffline {
      // Reminders need the server; the task itself is queued.
      invalidatePlanner(ref);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, l10n.savedOffline);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kind == ApiErrorKind.conflict && e.details.containsKey('server_record')) {
        invalidatePlanner(ref);
        Navigator.of(context).pop();
        showSnack(context, l10n.conflictReloaded);
        return;
      }
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Makes the task's scheduled reminders match the form. Returns false if that failed.
  Future<bool> _syncReminder(Task task, DateTime? dueAt) async {
    final before = _reminder.before;
    final wanted = (before == null || dueAt == null) ? null : dueAt.subtract(before);
    final current = _existingReminders;
    if (wanted != null && current.length == 1 && current.single.remindAt == wanted) return true;
    if (wanted == null && current.isEmpty) return true;
    final repo = ref.read(plannerRepositoryProvider);
    try {
      for (final r in current) {
        await repo.deleteReminder(r.id);
      }
      // A time already past cannot be reminded of (the server refuses it).
      if (wanted != null && wanted.isAfter(DateTime.now())) {
        await repo.addReminder(taskId: task.id, title: task.title, at: wanted);
      }
      return true;
    } on ApiException {
      return false;
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final task = widget.existing!;
    EditScope scope = EditScope.single;
    if (task.isRecurring) {
      final picked = await askScope(context, l10n.scopeDeleteMessage);
      if (picked == null) return;
      scope = picked;
    } else if (!await confirmDialog(context, title: l10n.confirmDeleteTitle, message: l10n.confirmDeleteTask)) {
      return;
    }
    if (!mounted) return;
    try {
      await ref.read(plannerRepositoryProvider).deleteTask(task.id, baseRevision: task.revision, scope: scope);
      invalidatePlanner(ref);
      if (mounted) {
        Navigator.of(context).pop();
        showSnack(context, l10n.deleted);
      }
    } on SavedOffline {
      invalidatePlanner(ref);
      if (mounted) {
        Navigator.of(context).pop();
        showSnack(context, l10n.savedOffline);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _date = dayOnly(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time == null ? TimeOfDay.now() : TimeOfDay(hour: _time!.hour, minute: _time!.minute),
    );
    if (picked != null) setState(() => _time = (hour: picked.hour, minute: picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final text = Theme.of(context).textTheme;
    final error = _error;
    const fields = ['title', 'description', 'priority', 'scheduled_for', 'due_at', 'recurrence_rule', 'goal_id'];
    final hasFieldError = fields.any((f) => error?.fieldError(f) != null);
    final goals = ref.watch(activeGoalsProvider).value ?? const <GoalOption>[];
    String? fieldError(String f) => error?.fieldError(f);

    return FormSheetBody(
      title: _editing ? l10n.editTask : l10n.newTask,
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
              if (error != null && !hasFieldError) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _title,
                label: l10n.taskTitleLabel,
                autofocus: !_editing,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
                errorText: fieldError('title'),
              ),
              const SizedBox(height: NovaSpace.l),
              Text(l10n.priorityLabel, style: text.labelLarge),
              const SizedBox(height: NovaSpace.s),
              Wrap(
                spacing: NovaSpace.s,
                runSpacing: NovaSpace.s,
                children: [
                  for (final p in TaskPriority.values)
                    ChoiceChip(
                      avatar: Icon(Icons.circle, size: 10, color: priorityColor(context, p)),
                      label: Text(priorityLabel(l10n, p)),
                      selected: _priority == p,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _priority = p),
                    ),
                ],
              ),
              const SizedBox(height: NovaSpace.m),
              _PickerRow(
                icon: Icons.event_outlined,
                label: l10n.dateLabel,
                value: _date == null ? l10n.noDate : DateFormat.yMMMEd(locale).format(_date!),
                onTap: _pickDate,
                onClear: _date == null || _isOccurrence
                    ? null
                    : () => setState(() {
                        _date = null;
                        _time = null;
                        _repeat = const Repeat(RepeatFreq.none);
                        _reminder = ReminderOption.none;
                      }),
                errorText: fieldError('scheduled_for'),
              ),
              _PickerRow(
                icon: Icons.schedule_rounded,
                label: l10n.timeLabel,
                value: _time == null ? l10n.noTime : DateFormat.Hm(locale).format(DateTime(2000, 1, 1, _time!.hour, _time!.minute)),
                onTap: _date == null ? null : _pickTime,
                onClear: _time == null
                    ? null
                    : () => setState(() {
                        _time = null;
                        _reminder = ReminderOption.none;
                      }),
                errorText: fieldError('due_at'),
              ),
              const SizedBox(height: NovaSpace.m),
              if (_isOccurrence)
                // The rule lives on the series; an occurrence only shows that it repeats.
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.repeat_rounded),
                  title: Text(l10n.repeatLabel),
                  trailing: Text(l10n.recurringBadge, style: text.labelLarge),
                )
              else
                DropdownButtonFormField<RepeatFreq>(
                  initialValue: _repeat.freq,
                  decoration: InputDecoration(
                    labelText: l10n.repeatLabel,
                    helperText: _date == null ? l10n.repeatNeedsDate : null,
                    errorText: fieldError('recurrence_rule'),
                  ),
                  onChanged: _date == null
                      ? null
                      : (f) => setState(() => _repeat = Repeat(f ?? RepeatFreq.none, weekdays: _repeat.weekdays, extra: _repeat.extra)),
                  items: [
                    DropdownMenuItem(value: RepeatFreq.none, child: Text(l10n.repeatNone)),
                    DropdownMenuItem(value: RepeatFreq.daily, child: Text(l10n.repeatDaily)),
                    DropdownMenuItem(value: RepeatFreq.weekly, child: Text(l10n.repeatWeekly)),
                    DropdownMenuItem(value: RepeatFreq.monthly, child: Text(l10n.repeatMonthly)),
                  ],
                ),
              if (!_isOccurrence && _repeat.freq == RepeatFreq.weekly && _date != null) ...[
                const SizedBox(height: NovaSpace.s),
                _WeekdayPicker(
                  selected: _repeat.weekdays.isEmpty ? {_date!.weekday} : _repeat.weekdays,
                  locale: locale,
                  onChanged: (days) => setState(() => _repeat = Repeat(RepeatFreq.weekly, weekdays: days, extra: _repeat.extra)),
                ),
              ],
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<ReminderOption>(
                key: ValueKey(('reminder', _reminder, _time == null)),
                initialValue: _reminder,
                decoration: InputDecoration(labelText: l10n.reminderLabel, helperText: _time == null ? l10n.reminderNeedsTime : null),
                onChanged: _time == null ? null : (o) => setState(() => _reminder = o ?? ReminderOption.none),
                items: [for (final o in ReminderOption.values) DropdownMenuItem(value: o, child: Text(o.label(l10n)))],
              ),
              if (goals.isNotEmpty || _goalId != null) ...[
                const SizedBox(height: NovaSpace.l),
                DropdownButtonFormField<String?>(
                  initialValue: _goalId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.goalLabel, errorText: fieldError('goal_id')),
                  onChanged: (v) => setState(() => _goalId = v),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.noGoal)),
                    for (final g in goals)
                      DropdownMenuItem(
                        value: g.id,
                        child: Text(g.title, overflow: TextOverflow.ellipsis),
                      ),
                    if (_goalId != null && goals.every((g) => g.id != _goalId))
                      DropdownMenuItem(value: _goalId, child: Text(l10n.goalLabel)),
                  ],
                ),
              ],
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _description,
                label: l10n.descriptionLabel,
                kind: NovaInputKind.multiline,
                errorText: fieldError('description'),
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

class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.icon, required this.label, required this.value, this.onTap, this.onClear, this.errorText});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: onTap != null,
      leading: Icon(icon),
      title: Text(label),
      subtitle: errorText == null ? null : Text(errorText!, style: TextStyle(color: context.nova.error)),
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: text.labelLarge),
          if (onClear != null)
            IconButton(
              tooltip: context.l10n.clear,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: onClear,
            ),
        ],
      ),
    );
  }
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({required this.selected, required this.locale, required this.onChanged});

  final Set<int> selected;
  final String locale;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    // 2024-01-01 was a Monday: day i (1..7) is 2024-01-0i.
    String name(int d) => DateFormat.E(locale).format(DateTime(2024, 1, d));
    return Wrap(
      spacing: NovaSpace.xs,
      runSpacing: NovaSpace.xs,
      children: [
        for (var d = 1; d <= 7; d++)
          FilterChip(
            label: Text(name(d)),
            selected: selected.contains(d),
            showCheckmark: false,
            onSelected: (on) {
              final next = {...selected};
              on ? next.add(d) : next.remove(d);
              if (next.isNotEmpty) onChanged(next);
            },
          ),
      ],
    );
  }
}
