import 'package:flutter/widgets.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

/// Locales NOVA ships with (docs/PRD.md): Uzbek is the default.
abstract final class NovaLocales {
  static const uz = Locale('uz');
  static const ru = Locale('ru');
  static const en = Locale('en');
  static const all = [uz, ru, en];
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
