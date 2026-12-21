import 'package:flutter/material.dart';

import '../theme/nova_colors.dart';
import '../theme/nova_tokens.dart';

enum NovaButtonVariant { primary, secondary, ghost, destructive, aurora }

enum NovaButtonSize { sm, md, lg }

/// Button from the design system (§6): press scale 0.97, loading keeps its width.
class NovaButton extends StatefulWidget {
  const NovaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = NovaButtonVariant.primary,
    this.size = NovaButtonSize.md,
    this.icon,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final NovaButtonVariant variant;
  final NovaButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  State<NovaButton> createState() => _NovaButtonState();
}

class _NovaButtonState extends State<NovaButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final height = switch (widget.size) {
      NovaButtonSize.sm => 36.0,
      NovaButtonSize.md => 48.0,
      NovaButtonSize.lg => 56.0,
    };
    final padding = switch (widget.size) {
      NovaButtonSize.sm => 14.0,
      NovaButtonSize.md => 20.0,
      NovaButtonSize.lg => 24.0,
    };

    final (Color? background, Gradient? gradient, Color foreground, BorderSide? border) = switch (widget.variant) {
      NovaButtonVariant.primary => (NovaBrand.indigo, null, Colors.white, null),
      NovaButtonVariant.secondary => (
        NovaBrand.indigo.withValues(alpha: dark ? 0.22 : 0.12),
        null,
        // Lighter indigo on dark surfaces keeps text contrast ≥ 4.5:1.
        dark ? const Color(0xFFA5A6FF) : NovaBrand.indigo,
        null,
      ),
      NovaButtonVariant.ghost => (Colors.transparent, null, c.textPrimary, BorderSide(color: c.border)),
      NovaButtonVariant.destructive => (c.error, null, Colors.white, null),
      NovaButtonVariant.aurora => (null, NovaBrand.aurora, Colors.white, null),
    };

    final label = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[Icon(widget.icon, size: 18, color: foreground), const SizedBox(width: NovaSpace.s)],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge!.copyWith(color: foreground),
          ),
        ),
      ],
    );

    final content = Stack(
      alignment: Alignment.center,
      children: [
        // The label stays in the tree (invisible) while loading so the width never jumps.
        Opacity(opacity: widget.loading ? 0 : 1, child: label),
        if (widget.loading) SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: foreground)),
      ],
    );

    final radius = BorderRadius.circular(NovaRadius.md);
    final button = Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: NovaMotion.fast,
        curve: NovaMotion.fastCurve,
        child: AnimatedOpacity(
          opacity: widget.onPressed == null ? 0.45 : 1,
          duration: NovaMotion.fast,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              gradient: gradient,
              borderRadius: radius,
              border: border == null ? null : Border.fromBorderSide(border),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: _enabled ? widget.onPressed : null,
                onHighlightChanged: (v) => setState(() => _pressed = v && _enabled),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height, minWidth: height),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: padding),
                    child: Center(widthFactor: 1, child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return widget.expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
