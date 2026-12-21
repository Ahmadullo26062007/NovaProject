import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_logo.dart';
import '../../../core/widgets/nova_states.dart';
import 'auth_controller.dart';

/// Shown while the session is being restored; on failure offers "Try again".
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NovaLogo(size: 56),
            const SizedBox(height: NovaSpace.m),
            Text(context.l10n.appTagline, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.nova.textSecondary)),
            const SizedBox(height: NovaSpace.x4),
            if (auth.hasError && !auth.isLoading)
              NovaErrorState(error: auth.error!, onRetry: () => ref.invalidate(authControllerProvider))
            else
              const SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),
          ],
        ),
      ),
    );
  }
}
