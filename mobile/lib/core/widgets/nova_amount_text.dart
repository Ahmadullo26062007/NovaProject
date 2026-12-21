import 'package:flutter/material.dart';

import '../money/money.dart';
import '../providers.dart';
import '../theme/nova_colors.dart';
import '../theme/nova_typography.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AmountKind { income, expense, neutral }

/// An amount with sign, colour and tabular digits. Colour is never the only signal:
/// income gets "+", expense gets "−" (accessibility, §2.3).
class NovaAmountText extends ConsumerWidget {
  const NovaAmountText(this.money, {super.key, this.kind = AmountKind.neutral, this.style});

  final Money money;
  final AmountKind kind;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider);
    final c = context.nova;
    final value = switch (kind) {
      AmountKind.income => money.abs(),
      AmountKind.expense => Money(-money.amount.abs(), money.currency),
      AmountKind.neutral => money,
    };
    final color = switch (kind) {
      AmountKind.income => c.income,
      AmountKind.expense => c.expense,
      AmountKind.neutral => null,
    };
    final base = style ?? Theme.of(context).textTheme.titleMedium!;

    return Text(
      MoneyFormat.format(value, locale, signed: kind == AmountKind.income),
      style: NovaTypography.amount(base).copyWith(color: color ?? base.color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
