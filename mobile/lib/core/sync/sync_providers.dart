import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../database/app_database.dart';
import '../providers.dart';
import 'sync_engine.dart';

/// Overridden in tests with an in-memory database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final syncEngineProvider = Provider<SyncEngine>((ref) => SyncEngine(ref.watch(appDatabaseProvider), ref.watch(apiClientProvider)));

final outboxCountProvider = StreamProvider<int>((ref) => ref.watch(appDatabaseProvider).watchOutboxCount());

final syncConflictsProvider = StreamProvider<List<SyncConflict>>((ref) => ref.watch(appDatabaseProvider).watchConflicts());

class SyncStatus {
  const SyncStatus({this.running = false, this.offline = false, this.lastSyncedAt, this.dataVersion = 0});

  final bool running;
  final bool offline;
  final DateTime? lastSyncedAt;

  /// Bumped whenever a run changed data: screens reload (see app.dart).
  final int dataVersion;

  SyncStatus copyWith({bool? running, bool? offline, DateTime? lastSyncedAt, int? dataVersion}) => SyncStatus(
    running: running ?? this.running,
    offline: offline ?? this.offline,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    dataVersion: dataVersion ?? this.dataVersion,
  );
}

final syncControllerProvider = NotifierProvider<SyncController, SyncStatus>(SyncController.new);

class SyncController extends Notifier<SyncStatus> {
  @override
  SyncStatus build() => const SyncStatus();

  /// Runs a sync; never throws (failures leave everything queued for the next try).
  Future<SyncReport?> syncNow() async {
    state = state.copyWith(running: true);
    try {
      final report = await ref.read(syncEngineProvider).run();
      if (!ref.mounted) return report;
      state = SyncStatus(
        offline: report.offline,
        lastSyncedAt: report.offline ? state.lastSyncedAt : clock.now(),
        dataVersion: state.dataVersion + (report.changedData || report.conflicts > 0 ? 1 : 0),
      );
      return report;
    } catch (e) {
      // e.g. the local database can't open (web build without the sqlite3 wasm files).
      debugPrint('sync failed: $e');
      if (ref.mounted) state = state.copyWith(running: false);
      return null;
    }
  }

  /// Called after a write was queued: try at once (cheap when still offline).
  void kick() => unawaited(syncNow());
}

/// Off in widget tests (no timers, no extra requests); on in the app.
final syncAutoStartProvider = Provider<bool>((ref) => true);

/// Keep alive from the app root: syncs after sign-in, on resume and every two minutes.
/// The local database belongs to one user: another account signing in starts from empty.
final syncSchedulerProvider = Provider<void>((ref) {
  if (!ref.watch(syncAutoStartProvider)) return;
  Timer? timer;
  AppLifecycleListener? lifecycle;

  void stop() {
    timer?.cancel();
    lifecycle?.dispose();
    timer = null;
    lifecycle = null;
  }

  Future<void> start(AuthState? auth) async {
    stop();
    if (auth is! Authenticated) return;
    final db = ref.read(appDatabaseProvider);
    if (await db.syncValue(ownerKey) != auth.user.id) {
      await db.clearAll();
      await db.setSyncValue(ownerKey, auth.user.id);
    }
    final sync = ref.read(syncControllerProvider.notifier);
    unawaited(sync.syncNow());
    timer = Timer.periodic(const Duration(minutes: 2), (_) => sync.syncNow());
    lifecycle = AppLifecycleListener(onResume: sync.kick);
  }

  ref.listen(authControllerProvider, (_, next) => unawaited(start(next.value)), fireImmediately: true);
  ref.onDispose(stop);
});

const ownerKey = 'owner_user_id';
