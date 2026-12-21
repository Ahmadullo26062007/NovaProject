import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/l10n/l10n.dart';
import 'package:nova/core/money/money.dart';
import 'package:nova/core/network/api_exception.dart';
import 'package:nova/core/widgets/nova_amount_text.dart';
import 'package:nova/core/widgets/nova_button.dart';
import 'package:nova/core/widgets/nova_card.dart';
import 'package:nova/core/widgets/nova_input.dart';
import 'package:nova/core/widgets/nova_states.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('button: tap, disabled and loading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      themed(
        Column(
          children: [
            NovaButton(label: 'Go', onPressed: () => taps++),
            const NovaButton(label: 'Off', onPressed: null),
            NovaButton(label: 'Busy', loading: true, onPressed: () => taps++),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.tap(find.text('Off'), warnIfMissed: false);
    await tester.tap(find.text('Busy'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 200));

    expect(taps, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('amount text: sign and colour by kind, locale-aware', (tester) async {
    await tester.pumpWidget(
      themed(
        Column(
          children: [
            NovaAmountText(Money.parse('9000000', 'UZS'), kind: AmountKind.income),
            NovaAmountText(Money.parse('150000', 'UZS'), kind: AmountKind.expense),
          ],
        ),
        overrides: await testOverrides(prefs: {'nova.locale': 'ru'}),
        locale: NovaLocales.ru,
      ),
    );

    expect(find.text('+9\u00A0000\u00A0000\u00A0сум'), findsOneWidget);
    expect(find.text('${MoneyFormat.minus}150\u00A0000\u00A0сум'), findsOneWidget);
  });

  testWidgets('password field toggles visibility', (tester) async {
    await tester.pumpWidget(themed(const NovaInput(label: 'Parol', kind: NovaInputKind.password)));
    EditableText field() => tester.widget<EditableText>(find.byType(EditableText));

    expect(field().obscureText, isTrue);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(field().obscureText, isFalse);
  });

  testWidgets('error state shows a localized network message and retries', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      themed(
        NovaErrorState(
          error: const ApiException(kind: ApiErrorKind.network),
          onRetry: () => retried = true,
        ),
      ),
    );
    await tester.pump();

    final l10n = AppLocalizations.of(tester.element(find.byType(NovaErrorState)));
    expect(find.text(l10n.errorNetwork), findsOneWidget);
    await tester.tap(find.text(l10n.retry));
    expect(retried, isTrue);
  });

  testWidgets('server message is shown for business errors', (tester) async {
    await tester.pumpWidget(
      themed(
        const NovaErrorState(
          error: ApiException(kind: ApiErrorKind.forbidden, code: 'PLAN_LIMIT_REACHED', message: 'Limitga yetdingiz'),
        ),
      ),
    );
    expect(find.text('Limitga yetdingiz'), findsOneWidget);
  });

  testWidgets('tappable card', (tester) async {
    var tapped = false;
    await tester.pumpWidget(themed(NovaCard(onTap: () => tapped = true, child: const Text('Card'))));
    await tester.tap(find.text('Card'));
    expect(tapped, isTrue);
  });
}
