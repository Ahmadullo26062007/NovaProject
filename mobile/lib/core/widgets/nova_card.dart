import 'package:flutter/material.dart';

import '../theme/nova_colors.dart';
import '../theme/nova_tokens.dart';

enum NovaCardVariant { plain, outlined, aurora }

/// Card from the design system: plain / outlined / aurora (gradient). Tappable cards get a ripple.
class NovaCard extends StatelessWidget {
  const NovaCard({
    super.key,
    required this.child,
    this.variant = NovaCardVariant.plain,
    this.onTap,
    this.padding = const EdgeInsets.all(NovaSpace.l),
  });

  final Widget child;
  final NovaCardVariant variant;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(NovaRadius.lg);

    final decoration = switch (variant) {
      NovaCardVariant.aurora => BoxDecoration(gradient: NovaBrand.aurora, borderRadius: radius),
      NovaCardVariant.outlined => BoxDecoration(
        color: c.surface,
        borderRadius: radius,
        border: Border.all(color: c.border),
      ),
      NovaCardVariant.plain => BoxDecoration(
        color: c.surface,
        borderRadius: radius,
        border: dark ? Border.all(color: c.border) : null,
        boxShadow: dark
            ? null
            : const [
                BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
                BoxShadow(color: Color(0x0F000000), blurRadius: 24, offset: Offset(0, 8)),
              ],
      ),
    };

    final content = DefaultTextStyle.merge(
      style: variant == NovaCardVariant.aurora ? const TextStyle(color: Colors.white) : null,
      child: IconTheme.merge(
        data: variant == NovaCardVariant.aurora ? const IconThemeData(color: Colors.white) : const IconThemeData(),
        child: Padding(padding: padding, child: child),
      ),
    );

    return DecoratedBox(
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null ? content : InkWell(borderRadius: radius, onTap: onTap, child: content),
      ),
    );
  }
}

/// "Stat" card: small title, large value, optional trend line.
class NovaStatCard extends StatelessWidget {
  const NovaStatCard({super.key, required this.title, required this.value, this.trend, this.icon, this.onTap});

  final String title;
  final Widget value;
  final Widget? trend;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return NovaCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: context.nova.textSecondary), const SizedBox(width: NovaSpace.s)],
              Expanded(child: Text(title, style: text.bodySmall)),
            ],
          ),
          const SizedBox(height: NovaSpace.s),
          DefaultTextStyle.merge(style: text.headlineMedium, child: value),
          if (trend != null) ...[const SizedBox(height: NovaSpace.xs), trend!],
        ],
      ),
    );
  }
}
