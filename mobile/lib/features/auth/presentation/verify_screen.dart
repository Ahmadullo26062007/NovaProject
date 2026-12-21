import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_banner.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/auth_repository.dart';
import '../data/otp_ticket.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';
import 'otp_widgets.dart';

/// Registration step 2: the code → token → home (the router moves on by itself).
class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key, required this.args});

  final VerifyArgs args;

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  late OtpTicket _ticket = widget.args.ticket;
  bool _loading = false;
  ApiException? _error;
  String? _info;

  @override
  void dispose() {
    _code.dispose();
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
      await ref.read(authControllerProvider.notifier).completeRegistration(widget.args.identifier, _code.text);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e);
        _code.clear();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Duration?> _resend() async {
    try {
      final ticket = await ref.read(authRepositoryProvider).resendOtp(widget.args.identifier, OtpPurpose.register);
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
    return AuthScaffold(
      title: l10n.otpTitle,
      subtitle: otpSentText(context, _ticket),
      onBack: () => context.pop(),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_info != null && error == null) ...[
                NovaBanner(text: _info!, tone: NovaBannerTone.success),
                const SizedBox(height: NovaSpace.l),
              ],
              if (error != null && error.fieldError('code') == null) ...[
                NovaBanner(text: NovaErrorState.messageFor(context, error)),
                const SizedBox(height: NovaSpace.l),
              ],
              OtpCodeField(controller: _code, errorText: error?.fieldError('code'), enabled: !_loading, onCompleted: (_) => _submit()),
              const SizedBox(height: NovaSpace.xxl),
              NovaButton(label: l10n.otpVerify, onPressed: _submit, loading: _loading, size: NovaButtonSize.lg, expand: true),
              const SizedBox(height: NovaSpace.l),
              OtpResendButton(initialWait: _ticket.resendIn, onResend: _resend),
              TextButton(onPressed: () => context.pop(), child: Text(l10n.otpWrongAccount)),
            ],
          ),
        ),
      ],
    );
  }
}
