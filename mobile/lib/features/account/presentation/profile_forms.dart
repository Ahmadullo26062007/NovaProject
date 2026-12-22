import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_sheets.dart';
import '../../../core/widgets/nova_states.dart';
import '../../auth/data/user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/validators.dart';
import '../data/account_repository.dart';

/// Mirrors backend config('nova.currencies').
const profileCurrencies = ['UZS', 'USD', 'EUR', 'RUB'];

/// Common zones for NOVA's users; the user's own zone is always offered too.
const profileTimezones = [
  'Asia/Tashkent',
  'Asia/Samarkand',
  'Asia/Almaty',
  'Asia/Bishkek',
  'Asia/Dushanbe',
  'Europe/Moscow',
  'Europe/Istanbul',
  'Asia/Dubai',
  'Asia/Seoul',
  'Europe/Berlin',
  'Europe/London',
  'America/New_York',
];

Future<void> showProfileForm(BuildContext context, User user) => showFormSheet<void>(context, builder: (_) => ProfileForm(user: user));

Future<void> showPasswordForm(BuildContext context) => showFormSheet<void>(context, builder: (_) => const PasswordForm());

class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({super.key, required this.user});

  final User user;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late String _currency = widget.user.baseCurrency;
  late String _timezone = widget.user.timezone;
  bool _saving = false;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final user = await ref.read(accountRepositoryProvider).updateProfile(name: _name.text, timezone: _timezone, baseCurrency: _currency);
      await ref.read(authControllerProvider.notifier).setUser(user);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, context.l10n.profileSaved);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    final zones = {...profileTimezones, widget.user.timezone}.toList();
    return FormSheetBody(
      title: l10n.profileEdit,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && error.fields.isEmpty) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _name,
                label: l10n.nameLabel,
                validator: (v) => AuthValidators.name(l10n, v),
                errorText: error?.fieldError('name'),
              ),
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: InputDecoration(labelText: l10n.profileCurrency, errorText: error?.fieldError('base_currency')),
                items: [for (final c in profileCurrencies) DropdownMenuItem(value: c, child: Text(c))],
                onChanged: (v) => setState(() => _currency = v ?? _currency),
              ),
              const SizedBox(height: NovaSpace.l),
              DropdownButtonFormField<String>(
                initialValue: _timezone,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.profileTimezone, errorText: error?.fieldError('timezone')),
                items: [for (final z in zones) DropdownMenuItem(value: z, child: Text(z.replaceAll('_', ' ')))],
                onChanged: (v) => setState(() => _timezone = v ?? _timezone),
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

class PasswordForm extends ConsumerStatefulWidget {
  const PasswordForm({super.key});

  @override
  ConsumerState<PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends ConsumerState<PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  bool _saving = false;
  ApiException? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(accountRepositoryProvider).changePassword(current: _current.text, password: _new.text);
      ref.invalidate(sessionsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, context.l10n.passwordChanged);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    return FormSheetBody(
      title: l10n.passwordChange,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && error.fields.isEmpty) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _current,
                label: l10n.passwordCurrent,
                kind: NovaInputKind.password,
                autofillHints: const [AutofillHints.password],
                validator: (v) => (v ?? '').isEmpty ? l10n.fieldRequired : null,
                errorText: error?.fieldError('current_password'),
              ),
              const SizedBox(height: NovaSpace.l),
              NovaInput(
                controller: _new,
                label: l10n.passwordNew,
                hint: l10n.passwordRulesHint,
                kind: NovaInputKind.password,
                autofillHints: const [AutofillHints.newPassword],
                validator: (v) => AuthValidators.password(l10n, v),
                errorText: error?.fieldError('password'),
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

/// Asks for the password before the 30-day deletion starts. Returns the password, or null if cancelled.
Future<String?> askDeletePassword(BuildContext context) => showDialog<String>(context: context, builder: (_) => const _DeleteDialog());

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.deleteAccountTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.deleteAccountBody),
          const SizedBox(height: NovaSpace.l),
          NovaInput(controller: _password, label: l10n.passwordLabel, kind: NovaInputKind.password, onChanged: (_) => setState(() {})),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: _password.text.isEmpty ? null : () => Navigator.of(context).pop(_password.text),
          child: Text(l10n.delete),
        ),
      ],
    );
  }
}
