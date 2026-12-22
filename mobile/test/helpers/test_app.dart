import 'package:go_router/go_router.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:nova/core/database/app_database.dart';
import 'package:nova/core/l10n/l10n.dart';
import 'package:nova/core/sync/sync_providers.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/core/theme/nova_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads the bundled variable fonts so goldens show real glyphs instead of boxes.
Future<void> loadNovaFonts() async {
  for (final (family, file) in [('Inter', 'Inter-Variable.ttf'), ('Manrope', 'Manrope-Variable.ttf')]) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    await (FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
  final icons = File('${_flutterRoot()}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)))).load();
  }
}

String _flutterRoot() =>
    Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;

Future<List<Override>> testOverrides({String? token, TokenStorage? tokens, Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  // Every test gets its own in-memory database on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final instance = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(instance),
    tokenStorageProvider.overrideWithValue(tokens ?? InMemoryTokenStorage(token)),
    appDatabaseProvider.overrideWith((ref) {
      final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      ref.onDispose(db.close);
      return db;
    }),
    syncAutoStartProvider.overrideWithValue(false),
  ];
}

/// Wraps [child] in themed, localized MaterialApp + ProviderScope.
Widget themed(
  Widget child, {
  List<Override> overrides = const [],
  Brightness brightness = Brightness.light,
  Locale locale = NovaLocales.uz,
}) {
  return ProviderScope(
    retry: noProviderRetry,
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.light ? NovaTheme.light() : NovaTheme.dark(),
      locale: locale,
      supportedLocales: NovaLocales.all,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    ),
  );
}

/// Like [themed], but with a real GoRouter so screens can navigate (context.go / push).
Widget themedRouter(GoRouter router, {List<Override> overrides = const [], Locale locale = NovaLocales.uz}) {
  return ProviderScope(
    retry: noProviderRetry,
    overrides: overrides,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: NovaTheme.light(),
      locale: locale,
      supportedLocales: NovaLocales.all,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    ),
  );
}
