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
import 'otp_widgets.dart';
import 'validators.dart';

/// Step 2 of the reset: code + new password. On success → login with a notice
/// (the server revokes all sessions on reset).
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.args});

  final VerifyArgs args;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  late OtpTicket _ticket = widget.args.ticket;
  bool _loading = false;
  ApiException? _error;
  String? _info;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(identifier: widget.args.identifier, code: _code.text, password: _password.text);
      if (mounted) context.go(Routes.login, extra: context.l10n.resetDone);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Duration?> _resend() async {
    try {
      final ticket = await ref.read(authRepositoryProvider).resendOtp(widget.args.identifier, OtpPurpose.resetPassword);
      if (mounted) {
        setState(() {
          _ticket = ticket;
          _error = null;
          _info = context.l10n.otpResent;
        });
      }
      return ticket.resendIn;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    final fieldErrors = error?.fieldError('code') != null || error?.fieldError('password') != null;
    return AuthScaffold(
      title: l10n.resetTitle,
      subtitle: l10n.resetSubtitle(_ticket.maskedIdentifier),
      onBack: () => context.pop(),
      children: [
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_info != null && error == null) ...[
                  NovaBanner(text: _info!, tone: NovaBannerTone.success),
                  const SizedBox(height: NovaSpace.l),
                ],
                if (error != null && !fieldErrors) ...[
                  NovaBanner(text: NovaErrorState.messageFor(context, error)),
                  const SizedBox(height: NovaSpace.l),
                ],
                OtpCodeField(controller: _code, errorText: error?.fieldError('code'), enabled: !_loading),
                const SizedBox(height: NovaSpace.l),
                NovaInput(
                  controller: _password,
                  label: l10n.newPasswordLabel,
                  hint: l10n.passwordRulesHint,
                  kind: NovaInputKind.password,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => AuthValidators.password(l10n, v),
                  errorText: error?.fieldError('password'),
                ),
                const SizedBox(height: NovaSpace.xxl),
                NovaButton(label: l10n.resetButton, onPressed: _submit, loading: _loading, size: NovaButtonSize.lg, expand: true),
                const SizedBox(height: NovaSpace.l),
                OtpResendButton(initialWait: _ticket.resendIn, onResend: _resend),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
