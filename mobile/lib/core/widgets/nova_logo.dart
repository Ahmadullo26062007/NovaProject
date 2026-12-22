import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/nova_colors.dart';
import '../theme/nova_typography.dart';

/// Kunim mark (four-point star) with an optional wordmark drawn in Manrope, so it adapts to
/// light/dark themes (the SVG wordmark has a fixed text colour).
class NovaLogo extends StatelessWidget {
  const NovaLogo({super.key, this.size = 40, this.showWordmark = true});

  final double size;
  final bool showWordmark;

  static const markAsset = 'assets/brand/nova-mark.svg';

  @override
  Widget build(BuildContext context) {
    final mark = SvgPicture.asset(markAsset, width: size, height: size, semanticsLabel: showWordmark ? null : 'Kunim');
    if (!showWordmark) return mark;

    return Semantics(
      label: 'Kunim',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          SizedBox(width: size * 0.3),
          Text(
            'KUNIM',
            style: TextStyle(
              fontFamily: NovaTypography.display,
              fontSize: size * 0.72,
              fontWeight: FontWeight.w800,
              fontVariations: const [FontVariation.weight(800)],
              letterSpacing: size * 0.06,
              color: context.nova.textPrimary,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
