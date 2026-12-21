import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/widgets/nova_states.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navPlanner)),
      body: NovaEmptyState(icon: Icons.event_note_outlined, title: l10n.plannerEmptyTitle, message: l10n.plannerEmptyBody),
    );
  }
}
