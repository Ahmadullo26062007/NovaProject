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
  });

  factory User.fromJson(Map<String, Object?> json) => User(
    id: json['id']! as String,
    name: (json['name'] as String?) ?? '',
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    locale: (json['locale'] as String?) ?? 'uz',
    timezone: (json['timezone'] as String?) ?? 'Asia/Tashkent',
    baseCurrency: (json['base_currency'] as String?) ?? 'UZS',
  );

  factory User.decode(String source) => User.fromJson((jsonDecode(source) as Map).cast<String, Object?>());

  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String locale;
  final String timezone;
  final String baseCurrency;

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
  };

  String encode() => jsonEncode(toJson());
}
