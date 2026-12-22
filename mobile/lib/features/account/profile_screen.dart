import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/l10n.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import '../auth/data/user.dart';
import '../auth/presentation/auth_controller.dart';
import 'data/account_models.dart';
import 'data/account_repository.dart';
import 'presentation/profile_forms.dart';

/// Opens a URL outside the app (export download). Overridden in tests.
final externalUrlLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Account hub: profile, plan, devices, recurring payments, data export, deletion.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = switch (ref.watch(authControllerProvider).value) {
      Authenticated(:final user) => user,
      _ => null,
    };
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final plan = ref.watch(subscriptionProvider).value?.plan;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, NovaSpace.xxl),
        children: [
          if (user.pendingDeletion) ...[DeletionBanner(user: user), const SizedBox(height: NovaSpace.l)],
          _Header(user: user, onEdit: () => showProfileForm(context, user)),
          const SizedBox(height: NovaSpace.l),
          NovaCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: Text(l10n.planTitle),
                  subtitle: plan == null ? null : Text(plan.name),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.plans),
                ),
                ListTile(
                  leading: const Icon(Icons.event_repeat_rounded),
                  title: Text(l10n.recurringTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.recurring),
                ),
                ListTile(
                  leading: const Icon(Icons.devices_rounded),
                  title: Text(l10n.sessionsTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.sessions),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded),
                  title: Text(l10n.passwordChange),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showPasswordForm(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: NovaSpace.l),
          const ExportCard(),
          const SizedBox(height: NovaSpace.l),
          if (!user.pendingDeletion)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: context.nova.error),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.deleteAccountTitle),
              onPressed: () => _delete(context, ref),
            ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final password = await askDeletePassword(context);
    if (password == null || !context.mounted) return;
    try {
      final user = await ref.read(accountRepositoryProvider).deleteAccount(password);
      await ref.read(authControllerProvider.notifier).setUser(user);
      ref.invalidate(sessionsProvider);
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.fieldError('password') ?? NovaErrorState.messageFor(context, e));
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.onEdit});

  final User user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return NovaCard(
      onTap: onEdit,
      padding: const EdgeInsets.all(NovaSpace.l),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: scheme.primaryContainer,
            child: Text(user.initials, style: text.titleMedium?.copyWith(color: scheme.onPrimaryContainer)),
          ),
          const SizedBox(width: NovaSpace.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: text.titleMedium),
                if ((user.email ?? user.phone) != null) Text(user.email ?? user.phone!, style: text.bodySmall),
                const SizedBox(height: 2),
                Text('${user.baseCurrency} · ${user.timezone.replaceAll('_', ' ')}', style: text.bodySmall),
              ],
            ),
          ),
          IconButton(tooltip: context.l10n.profileEdit, icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
        ],
      ),
    );
  }
}

/// "Your account will be erased on …" with a one-tap restore.
class DeletionBanner extends ConsumerStatefulWidget {
  const DeletionBanner({super.key, required this.user});

  final User user;

  @override
  ConsumerState<DeletionBanner> createState() => _DeletionBannerState();
}

class _DeletionBannerState extends ConsumerState<DeletionBanner> {
  bool _busy = false;

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      final user = await ref.read(accountRepositoryProvider).restoreAccount();
      await ref.read(authControllerProvider.notifier).setUser(user);
      if (mounted) showSnack(context, context.l10n.deletionRestored);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final locale = ref.watch(localeControllerProvider);
    final purge = widget.user.purgeAt;
    return Container(
      padding: const EdgeInsets.all(NovaSpace.m),
      decoration: BoxDecoration(color: c.error.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(NovaRadius.md)),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: c.error),
          const SizedBox(width: NovaSpace.m),
          Expanded(
            child: Text(
              purge == null ? l10n.deleteAccountTitle : l10n.deletionPending(DateFormat.yMMMd(locale.toLanguageTag()).format(purge)),
            ),
          ),
          TextButton(onPressed: _busy ? null : _restore, child: Text(l10n.deletionRestore)),
        ],
      ),
    );
  }
}

/// Request → poll while the queue builds the ZIP → open the signed link.
class ExportCard extends ConsumerStatefulWidget {
  const ExportCard({super.key});

  @override
  ConsumerState<ExportCard> createState() => _ExportCardState();
}

class _ExportCardState extends ConsumerState<ExportCard> {
  DataExport? _export;
  Timer? _poll;
  bool _busy = false;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      _set(await ref.read(accountRepositoryProvider).requestExport());
    } on ApiException catch (e) {
      if (mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _set(DataExport export) {
    if (!mounted) return;
    setState(() => _export = export);
    _poll?.cancel();
    if (export.inProgress) {
      _poll = Timer(const Duration(seconds: 3), () async {
        try {
          _set(await ref.read(accountRepositoryProvider).export(export.id));
        } on ApiException {
          // Try again on the next tick.
          if (mounted) _set(export);
        }
      });
    }
  }

  Future<void> _download() async {
    final url = _export?.downloadUrl;
    if (url == null) return;
    await ref.read(externalUrlLauncherProvider)(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final export = _export;
    final Widget action = switch (export?.status) {
      ExportStatus.pending || ExportStatus.processing => Row(
        children: [
          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: NovaSpace.m),
          Text(l10n.exportPreparing),
        ],
      ),
      ExportStatus.ready when export?.downloadUrl != null => FilledButton.icon(
        icon: const Icon(Icons.download_rounded),
        label: Text(l10n.exportDownload),
        onPressed: _download,
      ),
      _ => OutlinedButton.icon(icon: const Icon(Icons.archive_outlined), label: Text(l10n.exportStart), onPressed: _busy ? null : _start),
    };
    return NovaCard(
      padding: const EdgeInsets.all(NovaSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.exportTitle, style: text.titleSmall),
          const SizedBox(height: NovaSpace.xs),
          Text(l10n.exportBody, style: text.bodySmall),
          if (export?.status == ExportStatus.failed) ...[
            const SizedBox(height: NovaSpace.s),
            Text(l10n.exportFailed, style: text.bodySmall?.copyWith(color: context.nova.error)),
          ],
          const SizedBox(height: NovaSpace.m),
          action,
        ],
      ),
    );
  }
}
