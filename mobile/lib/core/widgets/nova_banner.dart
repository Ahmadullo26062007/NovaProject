import 'package:flutter/material.dart';

import '../theme/nova_colors.dart';
import '../theme/nova_tokens.dart';

enum NovaBannerTone { error, success, info }

/// Inline message box (form-level errors, confirmations).
class NovaBanner extends StatelessWidget {
  const NovaBanner({super.key, required this.text, this.tone = NovaBannerTone.error, this.actionLabel, this.onAction});

  final String text;
  final NovaBannerTone tone;

  /// Optional trailing button (e.g. "See plans").
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final (color, icon) = switch (tone) {
      NovaBannerTone.error => (c.error, Icons.info_outline_rounded),
      NovaBannerTone.success => (c.success, Icons.check_circle_outline_rounded),
      NovaBannerTone.info => (c.info, Icons.info_outline_rounded),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(NovaSpace.m),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(NovaRadius.md)),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: NovaSpace.s),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: color)),
            ),
            if (actionLabel != null && onAction != null)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: color, visualDensity: VisualDensity.compact),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
