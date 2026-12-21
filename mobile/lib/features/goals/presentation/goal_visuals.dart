import 'package:flutter/material.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/nova_colors.dart';
import '../../money/widgets/money_visuals.dart' show parseHex;
import '../data/goal_models.dart';

const goalPalette = ['#6366F1', '#10B981', '#F59E0B', '#EF4444', '#0EA5E9', '#EC4899', '#8B5CF6', '#14B8A6'];

Color goalColor(Goal g) => parseHex(g.color, NovaBrand.indigo);

IconData goalTypeIcon(GoalType t) => switch (t) {
  GoalType.financial => Icons.savings_outlined,
  GoalType.habit => Icons.repeat_rounded,
  GoalType.learning => Icons.school_outlined,
  GoalType.general => Icons.flag_outlined,
};

String goalTypeLabel(AppLocalizations l10n, GoalType t) => switch (t) {
  GoalType.financial => l10n.goalTypeFinancial,
  GoalType.habit => l10n.goalTypeHabit,
  GoalType.learning => l10n.goalTypeLearning,
  GoalType.general => l10n.goalTypeGeneral,
};

String modeLabel(AppLocalizations l10n, ProgressMode m) => switch (m) {
  ProgressMode.amount => l10n.modeAmount,
  ProgressMode.milestones => l10n.modeMilestones,
  ProgressMode.manual => l10n.modeManual,
};
