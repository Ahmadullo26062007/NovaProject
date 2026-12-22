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
import '../../home/dashboard_controller.dart';
import '../data/habit_models.dart';
import '../data/habits_repository.dart';

Future<void> showHabitForm(BuildContext context, {Habit? existing}) =>
    showFormSheet<void>(context, builder: (_) => HabitForm(existing: existing));

class HabitForm extends ConsumerStatefulWidget {
  const HabitForm({super.key, this.existing});

  final Habit? existing;

  @override
  ConsumerState<HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends ConsumerState<HabitForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);

  /// Fixed for this form: a retried create returns the same habit.
  final _createId = const Uuid().v7();
  late HabitFrequency _frequency = widget.existing?.frequency ?? HabitFrequency.daily;
  late Set<int> _weekdays = {...?widget.existing?.weekdays};
  late int _target = widget.existing?.targetPerDay ?? 1;
  late String? _reminder = widget.existing?.reminderTime;
  late String _icon = widget.existing?.icon ?? 'check';
  late String _color = widget.existing?.color ?? habitColors.first;
  bool _saving = false;
  bool _weekdaysMissing = false;
  ApiException? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final weeklyWithoutDays = _frequency == HabitFrequency.weekly && _weekdays.isEmpty;
    setState(() => _weekdaysMissing = weeklyWithoutDays);
    if (!(_form.currentState?.validate() ?? false) || weeklyWithoutDays) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = HabitInput(
      name: _name.text,
      icon: _icon,
      color: _color,
      frequency: _frequency,
      weekdays: _weekdays.toList(),
      targetPerDay: _target,
      reminderTime: _reminder,
    );
    final repo = ref.read(habitsRepositoryProvider);
    try {
      if (_editing) {
        await repo.update(widget.existing!.id, input, baseRevision: widget.existing!.revision);
      } else {
        await repo.create(input, id: _createId);
      }
      ref
        ..invalidate(habitsProvider)
        ..invalidate(habitProvider)
        ..invalidate(dashboardProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kind == ApiErrorKind.conflict) {
        ref
          ..invalidate(habitsProvider)
          ..invalidate(habitProvider);
        Navigator.of(context).pop();
        showSnack(context, context.l10n.conflictReloaded);
        return;
      }
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickReminder() async {
    final parts = (_reminder ?? '08:00').split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked != null && mounted) {
      setState(() => _reminder = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final error = _error;
    final hasFieldError = ['name', 'weekdays', 'target_per_day', 'reminder_time'].any((f) => error?.fieldError(f) != null);
    // 2024-01-01 was a Monday: ISO weekday n → that date + (n - 1) days.
    String dayName(int iso) => DateFormat.E(locale).format(DateTime(2024, 1, iso));

    return FormSheetBody(
      title: _editing ? l10n.habitEdit : l10n.habitNew,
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
                controller: _name,
                label: l10n.habitName,
                autofocus: !_editing,
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
                errorText: error?.fieldError('name'),
              ),
              const SizedBox(height: NovaSpace.l),
              SegmentedButton<HabitFrequency>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: HabitFrequency.daily, label: Text(l10n.habitDaily)),
                  ButtonSegment(value: HabitFrequency.weekly, label: Text(l10n.habitWeekly)),
                ],
                selected: {_frequency},
                onSelectionChanged: (s) => setState(() => _frequency = s.single),
              ),
              if (_frequency == HabitFrequency.weekly) ...[
                const SizedBox(height: NovaSpace.m),
                Wrap(
                  spacing: NovaSpace.xs,
                  runSpacing: NovaSpace.xs,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      FilterChip(
                        label: Text(dayName(d)),
                        selected: _weekdays.contains(d),
                        showCheckmark: false,
                        onSelected: (on) => setState(() {
                          _weekdays = on ? {..._weekdays, d} : ({..._weekdays}..remove(d));
                          _weekdaysMissing = false;
                        }),
                      ),
                  ],
                ),
                if (_weekdaysMissing || error?.fieldError('weekdays') != null)
                  Padding(
                    padding: const EdgeInsets.only(top: NovaSpace.xs),
                    child: Text(l10n.habitWeekdaysRequired, style: text.bodySmall!.copyWith(color: c.error)),
                  ),
              ],
              const SizedBox(height: NovaSpace.l),
              Row(
                children: [
                  Expanded(child: Text(l10n.habitTarget, style: text.bodyLarge)),
                  IconButton(
                    tooltip: '−',
                    onPressed: _target > 1 ? () => setState(() => _target--) : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  SizedBox(
                    width: 32,
                    child: Text('$_target', textAlign: TextAlign.center, style: text.titleMedium),
                  ),
                  IconButton(
                    tooltip: '+',
                    onPressed: _target < 100 ? () => setState(() => _target++) : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.alarm_rounded),
                title: Text(l10n.habitReminder),
                subtitle: Text(_reminder ?? l10n.habitNoReminder),
                onTap: _pickReminder,
                trailing: _reminder == null
                    ? null
                    : IconButton(
                        tooltip: l10n.habitNoReminder,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _reminder = null),
                      ),
              ),
              const SizedBox(height: NovaSpace.s),
              Text(l10n.habitAppearance, style: text.labelLarge),
              const SizedBox(height: NovaSpace.s),
              Wrap(
                spacing: NovaSpace.xs,
                runSpacing: NovaSpace.xs,
                children: [
                  for (final e in habitIcons.entries)
                    ChoiceChip(
                      label: Icon(e.value, size: 20, color: _icon == e.key ? habitColor(_color) : c.textSecondary),
                      selected: _icon == e.key,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _icon = e.key),
                    ),
                ],
              ),
              const SizedBox(height: NovaSpace.m),
              Wrap(
                spacing: NovaSpace.s,
                children: [
                  for (final hex in habitColors)
                    Semantics(
                      selected: _color == hex,
                      button: true,
                      label: hex,
                      child: InkResponse(
                        onTap: () => setState(() => _color = hex),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: habitColor(hex),
                            shape: BoxShape.circle,
                            border: _color == hex ? Border.all(color: c.textPrimary, width: 2.5) : null,
                          ),
                        ),
                      ),
                    ),
                ],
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
