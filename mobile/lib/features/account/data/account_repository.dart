import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import '../../auth/data/user.dart';
import 'account_models.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) => AccountRepository(ref.watch(apiClientProvider)));

final sessionsProvider = FutureProvider.autoDispose<List<Session>>((ref) => ref.watch(accountRepositoryProvider).sessions());
final plansProvider = FutureProvider.autoDispose<List<Plan>>((ref) => ref.watch(accountRepositoryProvider).plans());
final subscriptionProvider = FutureProvider.autoDispose<Subscription>((ref) => ref.watch(accountRepositoryProvider).subscription());

class AccountRepository {
  AccountRepository(this._api);

  final ApiClient _api;

  Future<User> updateProfile({String? name, String? timezone, String? baseCurrency}) async => User.fromJson(
    (await _api.patch('/profile', body: {'name': ?name?.trim(), 'timezone': ?timezone, 'base_currency': ?baseCurrency})).map,
  );

  /// Signs out every other device (server side).
  Future<void> changePassword({required String current, required String password}) =>
      _api.put('/profile/password', body: {'current_password': current, 'password': password, 'password_confirmation': password});

  Future<List<Session>> sessions() async => (await _api.get('/sessions')).list.map(Session.fromJson).toList();

  Future<void> revokeSession(String id) => _api.delete('/sessions/$id');

  Future<DataExport> requestExport() async => DataExport.fromJson((await _api.post('/account/export')).map);

  Future<DataExport> export(String id) async => DataExport.fromJson((await _api.get('/account/exports/$id')).map);

  /// Starts the 30-day grace period; this device stays signed in to allow a restore.
  Future<User> deleteAccount(String password) async {
    final data = (await _api.delete('/account', body: {'password': password})).map;
    return User.fromJson((data['user']! as Map).cast<String, Object?>());
  }

  Future<User> restoreAccount() async => User.fromJson((await _api.post('/account/restore')).map);

  Future<List<Plan>> plans() async => (await _api.get('/plans')).list.map(Plan.fromJson).toList();

  Future<Subscription> subscription() async => Subscription.fromJson((await _api.get('/subscription')).map);

  /// 501 NOT_IMPLEMENTED until a payment provider is connected (no fake payments).
  Future<void> checkout(String planCode) => _api.post('/subscription/checkout', body: {'plan': planCode});
}
