import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/l10n.dart';
import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/nova_theme.dart';
import 'core/sync/sync_providers.dart';
import 'features/goals/data/goals_providers.dart';
import 'features/money/data/money_providers.dart';
import 'features/notifications/data/push_registration.dart';
import 'features/planner/data/planner_providers.dart';

class NovaApp extends ConsumerWidget {
  const NovaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..watch(pushRegistrationProvider)
      ..watch(syncSchedulerProvider)
      // A sync that changed data: every screen showing it reloads.
      ..listen(syncControllerProvider.select((s) => s.dataVersion), (_, _) {
        invalidateMoney(ref);
        invalidatePlanner(ref);
        invalidateGoals(ref);
      });
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: NovaTheme.light(),
      darkTheme: NovaTheme.dark(),
      themeMode: ref.watch(themeModeControllerProvider),
      locale: ref.watch(localeControllerProvider),
      supportedLocales: NovaLocales.all,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(routerProvider),
    );
  }
}
