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
import '../data/auth_repository.dart';
import '../data/otp_ticket.dart';
import 'auth_scaffold.dart';
import 'validators.dart';

/// Step 1 of the reset: the server answers the same whether or not the account
/// exists (no account enumeration), so we always continue to the code screen.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_identifier.text);
      if (mounted) {
        final value = _identifier.text.trim();
        unawaited(
          context.push(
            Routes.reset,
            extra: VerifyArgs(identifier: value, ticket: OtpTicket.assumed(value)),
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
    return AuthScaffold(
      title: l10n.forgotTitle,
      subtitle: l10n.forgotSubtitle,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.login),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null && error.kind != ApiErrorKind.validation) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              NovaInput(
                controller: _identifier,
                label: l10n.identifierLabel,
                hint: l10n.identifierHint,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                autofillHints: const [AutofillHints.username, AutofillHints.email, AutofillHints.telephoneNumber],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) => AuthValidators.identifier(l10n, v),
                errorText: error?.fieldError('identifier'),
              ),
              const SizedBox(height: NovaSpace.xxl),
              NovaButton(label: l10n.sendCode, onPressed: _submit, loading: _loading, size: NovaButtonSize.lg, expand: true),
            ],
          ),
        ),
      ],
    );
  }
}
