import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_typography.dart';
import '../data/otp_ticket.dart';
import 'validators.dart';

/// One field for the 6-digit code: SMS/one-time-code autofill and paste work out of the box.
/// Calls [onCompleted] as soon as six digits are entered.
class OtpCodeField extends StatelessWidget {
  const OtpCodeField({super.key, required this.controller, this.errorText, this.onCompleted, this.enabled = true});

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onCompleted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final style = NovaTypography.amount(Theme.of(context).textTheme.headlineMedium!).copyWith(letterSpacing: 12);
    return TextFormField(
      controller: controller,
      enabled: enabled,
      autofocus: true,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: style,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
      validator: (v) => AuthValidators.otp(context.l10n, v),
      onChanged: (v) {
        if (v.length == 6) onCompleted?.call(v);
      },
      decoration: InputDecoration(labelText: context.l10n.otpCodeLabel, hintText: '••••••', errorText: errorText),
    );
  }
}

/// "Resend in 59 s" countdown that turns into a "Resend code" button.
class OtpResendButton extends StatefulWidget {
  const OtpResendButton({super.key, required this.initialWait, required this.onResend});

  final Duration initialWait;

  /// Sends a new code and returns the server's next wait.
  final Future<Duration?> Function() onResend;

  @override
  State<OtpResendButton> createState() => _OtpResendButtonState();
}

class _OtpResendButtonState extends State<OtpResendButton> {
  Timer? _timer;
  late int _left = widget.initialWait.inSeconds;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _start(widget.initialWait);
  }

  void _start(Duration wait) {
    _timer?.cancel();
    setState(() => _left = wait.inSeconds);
    if (_left <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      final wait = await widget.onResend();
      if (mounted && wait != null) _start(wait);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_left > 0) {
      return Center(
        child: Text(l10n.otpResendIn(_left), style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.nova.textTertiary)),
      );
    }
    return Center(
      child: TextButton.icon(
        onPressed: _sending ? null : _resend,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: Text(l10n.otpResend),
      ),
    );
  }
}

String otpSentText(BuildContext context, OtpTicket ticket) => ticket.channel == OtpChannel.sms
    ? context.l10n.otpSentSms(ticket.maskedIdentifier)
    : context.l10n.otpSentEmail(ticket.maskedIdentifier);
