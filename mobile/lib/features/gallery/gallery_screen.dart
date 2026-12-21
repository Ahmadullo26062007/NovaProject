import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/money/money.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_amount_text.dart';
import '../../core/widgets/nova_button.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_input.dart';
import '../../core/widgets/nova_logo.dart';
import '../../core/widgets/nova_states.dart';

/// Debug-only catalogue of design-system components (route /gallery).
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: NovaSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.labelMedium!.copyWith(color: context.nova.textTertiary)),
          const SizedBox(height: NovaSpace.m),
          Wrap(spacing: NovaSpace.m, runSpacing: NovaSpace.m, children: children),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.galleryTitle)),
      body: ListView(
        padding: const EdgeInsets.all(NovaSpace.screen),
        children: [
          section('LOGO', const [NovaLogo(size: 40), NovaLogo(size: 40, showWordmark: false)]),
          section('BUTTONS', [
            for (final v in NovaButtonVariant.values) NovaButton(label: v.name, variant: v, onPressed: () {}),
            NovaButton(label: 'loading', loading: true, onPressed: () {}),
            const NovaButton(label: 'disabled', onPressed: null),
            NovaButton(label: 'Icon', icon: Icons.add_rounded, size: NovaButtonSize.sm, onPressed: () {}),
          ]),
          section('AMOUNTS', [
            NovaAmountText(Money.parse('9000000', 'UZS'), kind: AmountKind.income),
            NovaAmountText(Money.parse('150000.50', 'UZS'), kind: AmountKind.expense),
            NovaAmountText(Money.parse('1500.5', 'USD')),
          ]),
          section('CARDS', [
            const SizedBox(width: 300, child: NovaCard(child: Text('plain'))),
            const SizedBox(
              width: 300,
              child: NovaCard(variant: NovaCardVariant.outlined, child: Text('outlined')),
            ),
            const SizedBox(
              width: 300,
              child: NovaCard(variant: NovaCardVariant.aurora, child: Text('aurora')),
            ),
            SizedBox(
              width: 300,
              child: NovaStatCard(
                title: 'Expense · December',
                icon: Icons.trending_down_rounded,
                value: NovaAmountText(Money.parse('4320000', 'UZS'), style: text.headlineMedium),
                trend: Text('−12.4%', style: text.bodySmall!.copyWith(color: context.nova.income)),
              ),
            ),
          ]),
          section('INPUTS', [
            const SizedBox(
              width: 320,
              child: NovaInput(label: 'Text', hint: 'Hint'),
            ),
            const SizedBox(
              width: 320,
              child: NovaInput(label: 'Password', kind: NovaInputKind.password),
            ),
            const SizedBox(
              width: 320,
              child: NovaInput(label: 'Amount', kind: NovaInputKind.amount, suffixText: 'so‘m'),
            ),
            const SizedBox(
              width: 320,
              child: NovaInput(label: 'Phone', kind: NovaInputKind.phone),
            ),
            const SizedBox(
              width: 320,
              child: NovaInput(hint: 'Search', kind: NovaInputKind.search),
            ),
            const SizedBox(
              width: 320,
              child: NovaInput(label: 'Error', errorText: 'Something is wrong'),
            ),
          ]),
          section('STATES', [
            const SizedBox(
              width: 320,
              child: NovaEmptyState(icon: Icons.inbox_outlined, title: 'Empty', message: 'Nothing here yet.'),
            ),
            SizedBox(
              width: 320,
              child: NovaErrorState(
                error: const ApiException(kind: ApiErrorKind.network),
                onRetry: () {},
              ),
            ),
            const SizedBox(width: 320, child: Column(children: [NovaSkeleton(height: 20), SizedBox(height: 8), NovaSkeleton(width: 200)])),
          ]),
        ],
      ),
    );
  }
}
