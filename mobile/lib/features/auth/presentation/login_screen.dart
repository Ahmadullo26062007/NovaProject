import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_logo.dart';
import '../../../core/widgets/nova_states.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(_identifier.text, _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final auth = ref.watch(authControllerProvider).value;
    final expired = auth is Unauthenticated && auth.sessionExpired;
    String? required(String? v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null;
    final error = _error;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(NovaSpace.screen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(alignment: Alignment.centerLeft, child: NovaLogo(size: 40)),
                      const SizedBox(height: NovaSpace.x4),
                      Text(l10n.loginTitle, style: text.headlineLarge),
                      const SizedBox(height: NovaSpace.xs),
                      Text(l10n.loginSubtitle, style: text.bodyMedium!.copyWith(color: context.nova.textSecondary)),
                      const SizedBox(height: NovaSpace.x3),
                      if (expired && error == null) ...[_Banner(text: l10n.errorSessionExpired), const SizedBox(height: NovaSpace.l)],
                      if (error != null && error.kind != ApiErrorKind.validation) ...[
                        _Banner(text: NovaErrorState.messageFor(context, error)),
                        const SizedBox(height: NovaSpace.l),
                      ],
                      NovaInput(
                        controller: _identifier,
                        label: l10n.identifierLabel,
                        hint: l10n.identifierHint,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username, AutofillHints.email, AutofillHints.telephoneNumber],
                        validator: required,
                        errorText: error?.fieldError('identifier'),
                      ),
                      const SizedBox(height: NovaSpace.l),
                      NovaInput(
                        controller: _password,
                        label: l10n.passwordLabel,
                        kind: NovaInputKind.password,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        validator: required,
                        errorText: error?.fieldError('password'),
                      ),
                      const SizedBox(height: NovaSpace.xxl),
                      NovaButton(label: l10n.loginButton, onPressed: _submit, loading: _loading, size: NovaButtonSize.lg, expand: true),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    return Container(
      padding: const EdgeInsets.all(NovaSpace.m),
      decoration: BoxDecoration(color: c.error.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(NovaRadius.md)),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: c.error, size: 20),
          const SizedBox(width: NovaSpace.s),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: c.error)),
          ),
        ],
      ),
    );
  }
}
