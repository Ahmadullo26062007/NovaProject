import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';

enum RecurringFrequency { daily, weekly, monthly, yearly }

class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.type,
    required this.walletId,
    this.categoryId,
    required this.amount,
    this.note,
    required this.frequency,
    this.interval = 1,
    this.dayOfMonth,
    this.weekdays = const [],
    required this.startsOn,
    this.endsOn,
    required this.nextRunOn,
    this.autoCreate = true,
    this.isActive = true,
    this.revision = 0,
  });

  factory RecurringRule.fromJson(Map<String, Object?> j) => RecurringRule(
    id: j['id']! as String,
    type: j['type']! as String,
    walletId: j['wallet_id']! as String,
    categoryId: j['category_id'] as String?,
    amount: Money.parse(j['amount']! as String, j['currency']! as String),
    note: j['note'] as String?,
    frequency: RecurringFrequency.values.asNameMap()[j['frequency']] ?? RecurringFrequency.monthly,
    interval: (j['interval'] as num?)?.toInt() ?? 1,
    dayOfMonth: (j['day_of_month'] as num?)?.toInt(),
    weekdays: [for (final d in (j['weekdays'] as List?) ?? const []) (d as num).toInt()],
    startsOn: DateTime.parse(j['starts_on']! as String),
    endsOn: j['ends_on'] == null ? null : DateTime.parse(j['ends_on']! as String),
    nextRunOn: DateTime.parse(j['next_run_on']! as String),
    autoCreate: j['auto_create'] != false,
    isActive: j['is_active'] != false,
    revision: (j['revision'] as num?)?.toInt() ?? 0,
  );

  final String id;

  /// income | expense
  final String type;
  final String walletId;
  final String? categoryId;
  final Money amount;
  final String? note;
  final RecurringFrequency frequency;
  final int interval;
  final int? dayOfMonth;
  final List<int> weekdays;
  final DateTime startsOn;
  final DateTime? endsOn;
  final DateTime nextRunOn;

  /// false = only a reminder, the user enters the payment.
  final bool autoCreate;
  final bool isActive;
  final int revision;
}

String _day(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class RecurringInput {
  const RecurringInput({
    required this.type,
    required this.walletId,
    this.categoryId,
    required this.amount,
    this.note,
    required this.frequency,
    required this.startsOn,
    this.endsOn,
    this.autoCreate = true,
  });

  final String type;
  final String walletId;
  final String? categoryId;

  /// Decimal string from the amount field ("250000.00").
  final String amount;
  final String? note;
  final RecurringFrequency frequency;
  final DateTime startsOn;
  final DateTime? endsOn;
  final bool autoCreate;

  Map<String, Object?> toJson() {
    final n = note?.trim();
    return {
      'type': type,
      'wallet_id': walletId,
      'category_id': categoryId,
      'amount': amount,
      'note': (n == null || n.isEmpty) ? null : n,
      'frequency': frequency.name,
      // The day repeats from the start date: monthly on its day, weekly on its weekday.
      'day_of_month': frequency == RecurringFrequency.monthly ? startsOn.day : null,
      'weekdays': frequency == RecurringFrequency.weekly ? [startsOn.weekday] : null,
      'starts_on': _day(startsOn),
      'ends_on': endsOn == null ? null : _day(endsOn!),
      'auto_create': autoCreate,
    };
  }
}

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) => RecurringRepository(ref.watch(apiClientProvider)));

final recurringProvider = FutureProvider.autoDispose<List<RecurringRule>>((ref) => ref.watch(recurringRepositoryProvider).list());

class RecurringRepository {
  RecurringRepository(this._api);

  final ApiClient _api;

  Future<List<RecurringRule>> list() async => (await _api.get('/recurring-transactions')).list.map(RecurringRule.fromJson).toList();

  Future<RecurringRule> create(RecurringInput input) async =>
      RecurringRule.fromJson((await _api.post('/recurring-transactions', body: {'id': const Uuid().v7(), ...input.toJson()})).map);

  Future<RecurringRule> update(String id, RecurringInput input) async =>
      RecurringRule.fromJson((await _api.patch('/recurring-transactions/$id', body: input.toJson())).map);

  Future<RecurringRule> setActive(String id, {required bool active}) async =>
      RecurringRule.fromJson((await _api.patch('/recurring-transactions/$id', body: {'is_active': active})).map);

  Future<void> delete(String id) => _api.delete('/recurring-transactions/$id');
}
