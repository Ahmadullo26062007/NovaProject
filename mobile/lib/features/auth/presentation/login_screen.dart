import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/otp_ticket.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';
import 'validators.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.notice});

  /// Shown above the form, e.g. after a password reset.
  final String? notice;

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
      if (!mounted) return;
      final otp = e.details['otp'];
      if (e.code == 'ACCOUNT_NOT_VERIFIED') {
        // Registered but never confirmed: the server has just sent a fresh code.
        final ticket = otp is Map ? OtpTicket.fromJson(otp.cast<String, Object?>()) : OtpTicket.assumed(_identifier.text.trim());
        unawaited(
          context.push(
            Routes.verify,
            extra: VerifyArgs(identifier: _identifier.text, ticket: ticket),
          ),
        );
      } else {
        setState(() => _error = e);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = ref.watch(authControllerProvider).value;
    final expired = auth is Unauthenticated && auth.sessionExpired;
    final error = _error;

    return AuthScaffold(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      children: [
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.notice != null && error == null) ...[
                  NovaBanner(text: widget.notice!, tone: NovaBannerTone.success),
                  const SizedBox(height: NovaSpace.l),
                ] else if (expired && error == null) ...[
                  NovaBanner(text: l10n.errorSessionExpired),
                  const SizedBox(height: NovaSpace.l),
                ],
                if (error != null && error.kind != ApiErrorKind.validation) ...[
                  NovaBanner(text: NovaErrorState.messageFor(context, error)),
                  const SizedBox(height: NovaSpace.l),
                ],
                NovaInput(
                  controller: _identifier,
                  label: l10n.identifierLabel,
                  hint: l10n.identifierHint,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username, AutofillHints.email, AutofillHints.telephoneNumber],
                  validator: (v) => AuthValidators.required(l10n, v),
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
                  validator: (v) => AuthValidators.required(l10n, v),
                  errorText: error?.fieldError('password'),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: () => context.push(Routes.forgot), child: Text(l10n.forgotPasswordLink)),
                ),
                const SizedBox(height: NovaSpace.l),
                NovaButton(label: l10n.loginButton, onPressed: _submit, loading: _loading, size: NovaButtonSize.lg, expand: true),
                const SizedBox(height: NovaSpace.l),
                AuthSwitchLink(prompt: l10n.noAccountPrompt, action: l10n.registerLink, onPressed: () => context.go(Routes.register)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
