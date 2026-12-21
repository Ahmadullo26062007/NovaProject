import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../network/api_exception.dart';
import '../theme/nova_colors.dart';
import '../theme/nova_tokens.dart';
import 'nova_button.dart';

/// Empty state: icon + title + one sentence + optional main action.
class NovaEmptyState extends StatelessWidget {
  const NovaEmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NovaSpace.x3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: NovaBrand.indigo.withValues(alpha: 0.10), shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: NovaBrand.indigo),
            ),
            const SizedBox(height: NovaSpace.l),
            Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: NovaSpace.s),
              Text(
                message!,
                style: text.bodyMedium!.copyWith(color: context.nova.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: NovaSpace.xl),
              NovaButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with a friendly, localized message and "Try again".
class NovaErrorState extends StatelessWidget {
  const NovaErrorState({super.key, required this.error, this.onRetry, this.compact = false});

  final Object error;
  final VoidCallback? onRetry;
  final bool compact;

  static String messageFor(BuildContext context, Object error) {
    final l10n = context.l10n;
    if (error is ApiException) {
      return switch (error.kind) {
        ApiErrorKind.network => l10n.errorNetwork,
        ApiErrorKind.server => l10n.errorServer,
        ApiErrorKind.unauthenticated when error.code == 'UNAUTHENTICATED' => l10n.errorSessionExpired,
        _ => error.message ?? l10n.errorUnknown,
      };
    }
    return l10n.errorUnknown;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final offline = error is ApiException && (error as ApiException).kind == ApiErrorKind.network;
    final message = Text(
      messageFor(context, error),
      style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: c.textSecondary),
      textAlign: compact ? TextAlign.start : TextAlign.center,
    );
    final icon = Icon(offline ? Icons.cloud_off_rounded : Icons.error_outline_rounded, color: offline ? c.textTertiary : c.error);
    final retry = onRetry == null
        ? null
        : NovaButton(
            label: context.l10n.retry,
            onPressed: onRetry,
            variant: NovaButtonVariant.secondary,
            size: NovaButtonSize.sm,
            icon: Icons.refresh_rounded,
          );

    if (compact) {
      return Row(
        children: [
          icon,
          const SizedBox(width: NovaSpace.m),
          Expanded(child: message),
          if (retry != null) ...[const SizedBox(width: NovaSpace.s), retry],
        ],
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NovaSpace.x3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTheme.merge(data: const IconThemeData(size: 40), child: icon),
            const SizedBox(height: NovaSpace.m),
            message,
            if (retry != null) ...[const SizedBox(height: NovaSpace.l), retry],
          ],
        ),
      ),
    );
  }
}

/// Shimmering placeholder in the shape of the real layout (1.2 s loop). Static when the
/// system asks for reduced motion.
class NovaSkeleton extends StatefulWidget {
  const NovaSkeleton({super.key, this.width, this.height = 16, this.radius = NovaRadius.sm});

  final double? width;
  final double height;
  final double radius;

  @override
  State<NovaSkeleton> createState() => _NovaSkeletonState();
}

class _NovaSkeletonState extends State<NovaSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final base = c.border;
    final highlight = Color.lerp(c.border, c.surface, 0.6)!;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value * 2 - 0.5;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [base, highlight, base],
              stops: [(t - 0.3).clamp(0, 1), t.clamp(0, 1), (t + 0.3).clamp(0, 1)],
            ),
          ),
        );
      },
    );
  }
}
