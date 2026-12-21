/// What the server tells us after sending a code (OtpTicket on the backend).
/// The identifier is already masked ("a***z@nova.uz", "+99890*****67").
class OtpTicket {
  const OtpTicket({required this.maskedIdentifier, required this.channel, required this.expiresIn, required this.resendIn});

  factory OtpTicket.fromJson(Map<String, Object?> json) => OtpTicket(
    maskedIdentifier: (json['identifier'] as String?) ?? '',
    channel: json['channel'] == 'sms' ? OtpChannel.sms : OtpChannel.email,
    expiresIn: Duration(seconds: (json['expires_in'] as num?)?.toInt() ?? 300),
    resendIn: Duration(seconds: (json['resend_in'] as num?)?.toInt() ?? 60),
  );

  /// Used where the server confirms without a ticket (password reset request).
  factory OtpTicket.assumed(String identifier) => OtpTicket(
    maskedIdentifier: identifier,
    channel: identifier.contains('@') ? OtpChannel.email : OtpChannel.sms,
    expiresIn: const Duration(minutes: 5),
    resendIn: const Duration(seconds: 60),
  );

  final String maskedIdentifier;
  final OtpChannel channel;
  final Duration expiresIn;
  final Duration resendIn;
}

enum OtpChannel { email, sms }

enum OtpPurpose {
  register('register'),
  resetPassword('reset_password');

  const OtpPurpose(this.api);

  final String api;
}

/// Arguments for the code screens (passed as go_router `extra`).
class VerifyArgs {
  const VerifyArgs({required this.identifier, required this.ticket});

  /// Raw identifier as the user typed it (sent back to the server, never shown).
  final String identifier;
  final OtpTicket ticket;
}
