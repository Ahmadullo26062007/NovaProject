import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import 'dashboard.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) => DashboardRepository(ref.watch(apiClientProvider)));

class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<Dashboard> fetch() async => Dashboard.fromJson((await _api.get('/dashboard')).map);

  Future<void> setTaskDone(String taskId, {required bool done}) => _api.post('/tasks/$taskId/${done ? 'complete' : 'reopen'}');

  Future<void> saveWidgets(List<WidgetSetting> widgets) =>
      _api.patch('/settings', body: {'dashboard_widgets': widgets.map((w) => w.toJson()).toList()});
}
