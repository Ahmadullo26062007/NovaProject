import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/widgets/nova_states.dart';

class MoneyScreen extends StatelessWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navMoney)),
      body: NovaEmptyState(icon: Icons.account_balance_wallet_outlined, title: l10n.moneyEmptyTitle, message: l10n.moneyEmptyBody),
    );
  }
}
