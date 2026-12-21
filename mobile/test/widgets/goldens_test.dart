import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/money/money.dart';
import 'package:nova/core/theme/nova_tokens.dart';
import 'package:nova/core/widgets/nova_amount_text.dart';
import 'package:nova/core/widgets/nova_button.dart';
import 'package:nova/core/widgets/nova_card.dart';
import 'package:nova/core/widgets/nova_input.dart';
import 'package:nova/core/widgets/nova_states.dart';

import '../helpers/test_app.dart';

/// Visual regression for the core components, light + dark.
/// Update after an intentional change: flutter test --update-goldens test/widgets/goldens_test.dart
void main() {
  setUpAll(loadNovaFonts);

  Widget board() => Padding(
    padding: const EdgeInsets.all(NovaSpace.l),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in NovaButtonVariant.values) NovaButton(label: v.name, variant: v, onPressed: () {}),
            const NovaButton(label: 'disabled', onPressed: null),
          ],
        ),
        const SizedBox(height: 16),
        NovaStatCard(
          title: 'Xarajat · Dekabr',
          icon: Icons.trending_down_rounded,
          value: NovaAmountText(Money.parse('4320000', 'UZS'), kind: AmountKind.expense),
        ),
        const SizedBox(height: 16),
        const NovaCard(variant: NovaCardVariant.aurora, child: Text('Jami balans')),
        const SizedBox(height: 16),
        const NovaInput(label: 'Summa', kind: NovaInputKind.amount, suffixText: 'so‘m'),
        const SizedBox(height: 16),
        const NovaInput(label: 'Email', errorText: 'Majburiy maydon'),
        const SizedBox(height: 16),
        const NovaEmptyState(icon: Icons.flag_outlined, title: 'Maqsadlar yo‘q', message: 'Birinchi maqsadingizni qo‘shing.'),
      ],
    ),
  );

  for (final brightness in Brightness.values) {
    testWidgets('components ${brightness.name}', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        themed(
          board(),
          brightness: brightness,
          overrides: await testOverrides(prefs: {'nova.locale': 'uz'}),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/components_${brightness.name}.png'));
    });
  }
}
