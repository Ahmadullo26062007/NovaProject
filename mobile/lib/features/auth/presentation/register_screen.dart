import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/auth_repository.dart';
import '../data/otp_ticket.dart';
import 'auth_scaffold.dart';
import 'validators.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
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
      final ticket = await ref
          .read(authRepositoryProvider)
          .register(
            name: _name.text,
            identifier: _identifier.text,
            password: _password.text,
            locale: ref.read(localeControllerProvider).languageCode,
          );
      if (mounted) {
        unawaited(
          context.push(
            Routes.verify,
            extra: VerifyArgs(identifier: _identifier.text, ticket: ticket),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    // The server reports the identifier as "email" or "phone".
    final identifierError = error?.fieldError('email') ?? error?.fieldError('phone') ?? error?.fieldError('identifier');

    return AuthScaffold(
      title: l10n.registerTitle,
      subtitle: l10n.registerSubtitle,
      children: [
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null && error.kind != ApiErrorKind.validation) ...[
                  NovaBanner(text: NovaErrorState.messageFor(context, error)),
                  const SizedBox(height: NovaSpace.l),
                ],
                NovaInput(
                  controller: _name,
                  label: l10n.nameLabel,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => AuthValidators.name(l10n, v),
                  errorText: error?.fieldError('name'),
                ),
                const SizedBox(height: NovaSpace.l),
                NovaInput(
                  controller: _identifier,
                  label: l10n.identifierLabel,
                  hint: l10n.identifierHint,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email, AutofillHints.telephoneNumber],
                  validator: (v) => AuthValidators.identifier(l10n, v),
                  errorText: identifierError,
                ),
                const SizedBox(height: NovaSpace.l),
                NovaInput(
                  controller: _password,
                  label: l10n.passwordLabel,
                  hint: l10n.passwordRulesHint,
                  kind: NovaInputKind.password,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => AuthValidators.password(l10n, v),
                  errorText: error?.fieldError('password'),
                ),
                const SizedBox(height: NovaSpace.xxl),
                NovaButton(label: l10n.registerButton, onPressed: _submit, loading: _loading, size: NovaButtonSize.lg, expand: true),
                const SizedBox(height: NovaSpace.m),
                Text(
                  l10n.termsNote,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(color: context.nova.textTertiary),
                ),
                const SizedBox(height: NovaSpace.l),
                AuthSwitchLink(prompt: l10n.haveAccountPrompt, action: l10n.loginButton, onPressed: () => context.go(Routes.login)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
