import '../../../core/money/money.dart';

class Session {
  const Session({required this.id, required this.platform, this.name, this.appVersion, this.lastSeenAt, this.current = false});

  factory Session.fromJson(Map<String, Object?> j) => Session(
    id: j['id']! as String,
    platform: (j['platform'] as String?) ?? 'other',
    name: j['name'] as String?,
    appVersion: j['app_version'] as String?,
    lastSeenAt: DateTime.tryParse(j['last_seen_at'] as String? ?? '')?.toLocal(),
    current: j['current'] == true,
  );

  final String id;
  final String platform;
  final String? name;
  final String? appVersion;
  final DateTime? lastSeenAt;
  final bool current;
}

enum ExportStatus { pending, processing, ready, failed, expired }

class DataExport {
  const DataExport({required this.id, required this.status, this.sizeBytes, this.downloadUrl, this.expiresAt});

  factory DataExport.fromJson(Map<String, Object?> j) => DataExport(
    id: j['id']! as String,
    status: ExportStatus.values.asNameMap()[j['status']] ?? ExportStatus.pending,
    sizeBytes: (j['size_bytes'] as num?)?.toInt(),
    downloadUrl: j['download_url'] as String?,
    expiresAt: DateTime.tryParse(j['expires_at'] as String? ?? '')?.toLocal(),
  );

  final String id;
  final ExportStatus status;
  final int? sizeBytes;
  final String? downloadUrl;
  final DateTime? expiresAt;

  bool get inProgress => status == ExportStatus.pending || status == ExportStatus.processing;
}

class Plan {
  const Plan({required this.code, required this.name, required this.price, required this.limits, required this.features});

  factory Plan.fromJson(Map<String, Object?> j) {
    final price = (j['price']! as Map).cast<String, Object?>();
    return Plan(
      code: j['code']! as String,
      name: j['name']! as String,
      price: Money.parse(price['amount']! as String, price['currency']! as String),
      limits: ((j['limits'] as Map?) ?? const {}).cast<String, Object?>(),
      features: ((j['features'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v == true)),
    );
  }

  final String code;
  final String name;
  final Money price;
  final Map<String, Object?> limits;
  final Map<String, bool> features;

  bool get isFree => price.amount.sign == 0;

  /// null = unlimited.
  int? limit(String key) => (limits[key] as num?)?.toInt();
}

class Subscription {
  const Subscription({required this.plan, required this.status, this.currentPeriodEnd});

  factory Subscription.fromJson(Map<String, Object?> j) => Subscription(
    plan: Plan.fromJson((j['plan']! as Map).cast<String, Object?>()),
    status: (j['status'] as String?) ?? 'active',
    currentPeriodEnd: DateTime.tryParse(j['current_period_end'] as String? ?? '')?.toLocal(),
  );

  final Plan plan;
  final String status;
  final DateTime? currentPeriodEnd;
}
