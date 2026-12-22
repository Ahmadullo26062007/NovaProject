import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_button.dart';
import '../auth/presentation/auth_controller.dart';
import '../notifications/presentation/notification_settings_section.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const _SettingsSheet());
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  static const _languages = {'uz': 'O‘zbekcha', 'ru': 'Русский', 'en': 'English'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeControllerProvider);
    final locale = ref.watch(localeControllerProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NovaSpace.screen, 0, NovaSpace.screen, NovaSpace.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.settingsTitle, style: text.headlineSmall),
            const SizedBox(height: NovaSpace.m),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline_rounded),
              title: Text(l10n.accountMenu),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).pop();
                context.push(Routes.profile);
              },
            ),
            const SizedBox(height: NovaSpace.m),
            Text(l10n.themeLabel, style: text.titleMedium),
            const SizedBox(height: NovaSpace.s),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: ThemeMode.system, label: _OneLine(l10n.themeSystem), icon: const Icon(Icons.brightness_auto_outlined)),
                ButtonSegment(value: ThemeMode.light, label: _OneLine(l10n.themeLight), icon: const Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.dark, label: _OneLine(l10n.themeDark), icon: const Icon(Icons.dark_mode_outlined)),
              ],
              selected: {mode},
              onSelectionChanged: (s) => ref.read(themeModeControllerProvider.notifier).set(s.first),
            ),
            const SizedBox(height: NovaSpace.xl),
            Text(l10n.languageLabel, style: text.titleMedium),
            const SizedBox(height: NovaSpace.s),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [for (final e in _languages.entries) ButtonSegment(value: e.key, label: _OneLine(e.value))],
              selected: {locale.languageCode},
              onSelectionChanged: (s) => ref.read(localeControllerProvider.notifier).set(Locale(s.first)),
            ),
            const SizedBox(height: NovaSpace.xl),
            Text(l10n.notificationsTitle, style: text.titleMedium),
            const NotificationSettingsSection(),
            if (kDebugMode) ...[
              const SizedBox(height: NovaSpace.l),
              TextButton.icon(
                icon: const Icon(Icons.widgets_outlined),
                label: Text(l10n.galleryTitle),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(Routes.gallery);
                },
              ),
            ],
            const SizedBox(height: NovaSpace.xxl),
            NovaButton(
              label: l10n.logout,
              icon: Icons.logout_rounded,
              variant: NovaButtonVariant.ghost,
              expand: true,
              onPressed: () {
                Navigator.of(context).pop();
                ref.read(authControllerProvider.notifier).logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Segment label kept on one line: narrow phones shrink it slightly instead of breaking a word.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));
}
