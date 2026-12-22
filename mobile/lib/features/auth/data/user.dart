import 'dart:convert';

/// The signed-in user's profile (UserResource). No secrets.
class User {
  const User({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    required this.locale,
    required this.timezone,
    required this.baseCurrency,
    this.status = 'active',
    this.deletionRequestedAt,
  });

  factory User.fromJson(Map<String, Object?> json) => User(
    id: json['id']! as String,
    name: (json['name'] as String?) ?? '',
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    locale: (json['locale'] as String?) ?? 'uz',
    timezone: (json['timezone'] as String?) ?? 'Asia/Tashkent',
    baseCurrency: (json['base_currency'] as String?) ?? 'UZS',
    status: (json['status'] as String?) ?? 'active',
    deletionRequestedAt: DateTime.tryParse(json['deletion_requested_at'] as String? ?? '')?.toLocal(),
  );

  factory User.decode(String source) => User.fromJson((jsonDecode(source) as Map).cast<String, Object?>());

  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String locale;
  final String timezone;
  final String baseCurrency;

  /// active | pending_deletion (restorable for 30 days).
  final String status;
  final DateTime? deletionRequestedAt;

  bool get pendingDeletion => status == 'pending_deletion';

  /// The day the account is erased if not restored.
  DateTime? get purgeAt => deletionRequestedAt?.add(const Duration(days: 30));

  /// "Aziz Rahimov" → "AR".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  /// First name for greetings ("Aziz Rahimov" → "Aziz").
  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'locale': locale,
    'timezone': timezone,
    'base_currency': baseCurrency,
    'status': status,
    'deletion_requested_at': deletionRequestedAt?.toUtc().toIso8601String(),
  };

  String encode() => jsonEncode(toJson());
}
