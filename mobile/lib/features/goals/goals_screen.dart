import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/widgets/nova_states.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navGoals)),
      body: NovaEmptyState(icon: Icons.flag_outlined, title: l10n.goalsEmptyTitle, message: l10n.goalsEmptyBody),
    );
  }
}
