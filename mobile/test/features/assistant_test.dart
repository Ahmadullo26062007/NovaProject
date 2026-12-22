import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/assistant/assistant_screen.dart';
import 'package:nova/features/assistant/conversations_screen.dart';
import 'package:nova/features/assistant/data/speech_input.dart';
import 'package:nova/features/assistant/data/speech_output.dart';
import 'package:nova/features/assistant/presentation/chat_widgets.dart';

import '../helpers/assistant_fixture.dart';
import '../helpers/fake_backend.dart';
import '../helpers/test_app.dart';

const send = 'POST /ai/conversations/conv-1/messages/stream';
const history = 'GET /ai/conversations/conv-1/messages';

Future<FakeBackend> pumpAssistant(
  WidgetTester tester,
  Map<String, Handler> routes, {
  String at = Routes.assistant,
  Size size = const Size(420, 900),
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend({
    'GET /ai/usage': (_) => (200, usageOk(used: 0)),
    'POST /ai/conversations': (_) => (201, ok({'id': 'conv-1', 'title': null, 'last_message_at': null})),
    ...routes,
  });
  final tokens = InMemoryTokenStorage('1|t');
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: Routes.assistant,
        builder: (_, _) => const AssistantScreen(),
        routes: [
          GoRoute(path: 'history', builder: (_, _) => const ConversationsScreen()),
          GoRoute(
            path: 'c/:id',
            builder: (_, s) => AssistantScreen(key: ValueKey(s.pathParameters['id']), conversationId: s.pathParameters['id']),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    themedRouter(
      router,
      overrides: [
        ...await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz'}),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: backend, retryDelays: const []),
        ),
        ...extra,
      ],
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

(int, Map<String, Object?>) _subscription({required bool voice}) => (
  200,
  ok({
    'plan': {
      'code': voice ? 'pro' : 'plus',
      'name': voice ? 'Pro' : 'Plus',
      'price': {'amount': voice ? '99000.00' : '49000.00', 'currency': 'UZS'},
      'limits': <String, Object?>{},
      'features': {'voice': voice},
    },
    'status': 'active',
    'current_period_end': null,
  }),
);

class _FakeSpeech implements SpeechInput {
  SpeechUnavailable? problem;
  bool hasLanguage = true;
  String? language;
  void Function(String)? _onText;
  VoidCallback? _onDone;
  int stops = 0;

  @override
  Future<SpeechUnavailable?> prepare() async => problem;

  @override
  Future<bool> supports(String languageCode) async => hasLanguage;

  @override
  Future<void> listen({required String languageCode, required void Function(String text) onText, required VoidCallback onDone}) async {
    language = languageCode;
    _onText = onText;
    _onDone = onDone;
  }

  void say(String words) => _onText!(words);

  void finish() => _onDone?.call();

  @override
  Future<void> stop() async {
    stops++;
    finish();
  }

  @override
  Future<void> cancel() async => finish();
}

class _FakeVoice implements SpeechOutput {
  bool hasLanguage = true;
  final spoken = <String>[];
  String? language;
  VoidCallback? _onDone;
  int stops = 0;

  @override
  Future<bool> supports(String languageCode) async => hasLanguage;

  @override
  Future<void> speak(String text, {required String languageCode, required VoidCallback onDone}) async {
    spoken.add(text);
    language = languageCode;
    _onDone = onDone;
  }

  void finish() {
    final done = _onDone;
    _onDone = null;
    done?.call();
  }

  @override
  Future<void> stop() async {
    stops++;
    finish();
  }
}

Future<void> typeAndSend(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.bySemanticsLabel('Yuborish'));
  await tester.pumpAndSettle();
}

/// Existing chat with one proposal waiting for confirmation.
Map<String, Handler> chatWithProposal({String status = 'pending'}) => {
  history: (_) => (
    200,
    page([
      messageJson(
        'm-2',
        'Tushlik uchun 45 000 so‘mlik xarajatni tayyorladim. Tasdiqlaysizmi?',
        actions: [actionJson('a-1', status: status)],
        at: '2026-12-22T08:00:05Z',
      ),
      messageJson('m-1', 'Bugun tushlikka 45 000 sarfladim', role: 'user'),
    ]),
  ),
};

void main() {
  group('golden', () {
    setUpAll(loadNovaFonts);

    testWidgets('chat with confirmation cards', (tester) async {
      await pumpAssistant(tester, {
        'GET /ai/usage': (_) => (200, usageOk(used: 2)),
        history: (_) => (
          200,
          page([
            messageJson(
              'm-4',
              'Ertaga soat 10:00 ga **shifokor** vazifasini tayyorladim. Tasdiqlang:',
              actions: [
                actionJson(
                  'a-2',
                  tool: 'create_task',
                  summary: 'Vazifa: Shifokorga borish · 23.12.2026 10:00 · eslatma 09:30',
                  payload: {'title': 'Shifokorga borish'},
                ),
              ],
              at: '2026-12-22T08:01:05Z',
            ),
            messageJson('m-3', 'Ertaga 10 da shifokorga borishni eslat', role: 'user', at: '2026-12-22T08:01:00Z'),
            messageJson(
              'm-2',
              'Yozib qo‘ydim.',
              actions: [actionJson('a-1', status: 'executed')],
              at: '2026-12-22T08:00:05Z',
            ),
            messageJson('m-1', 'Bugun tushlikka 45 000 sarfladim', role: 'user'),
          ]),
        ),
      }, at: Routes.assistantChat('conv-1'));

      await expectLater(find.byType(AssistantScreen), matchesGoldenFile('goldens/assistant_chat.png'));
    });
  });

  testWidgets('new chat: a suggestion creates the conversation, sends it and shows the reply with its card', (tester) async {
    final backend = await pumpAssistant(tester, {
      send: (_) => (200, streamOk(messageJson('m-2', 'Naqd hamyonda 1 250 000 so‘m bor.'), used: 1)),
    });

    expect(find.text('Nimadan boshlaymiz?'), findsOneWidget);
    expect(find.text('Bugun 0/5'), findsOneWidget);

    await tester.tap(find.text('Balansim qancha?'));
    await tester.pumpAndSettle();

    expect(backend.called('POST /ai/conversations'), hasLength(1));
    expect(backend.body(send), {'content': 'Balansim qancha?'});
    expect(find.text('Balansim qancha?'), findsOneWidget); // the user's bubble
    expect(find.text('Naqd hamyonda 1 250 000 so‘m bor.'), findsOneWidget);
    expect(find.text('Bugun 1/5'), findsOneWidget);

    // The second message reuses the conversation.
    await typeAndSend(tester, 'Rahmat');
    expect(backend.called('POST /ai/conversations'), hasLength(1));
    expect(backend.called(send), hasLength(2));
  });

  testWidgets('a proposal changes nothing until confirmed; confirm runs it on the server', (tester) async {
    final backend = await pumpAssistant(tester, {
      ...chatWithProposal(),
      'POST /ai/pending-actions/a-1/confirm': (_) => (200, ok(actionJson('a-1', status: 'executed'))),
    }, at: Routes.assistantChat('conv-1'));

    expect(find.text('Xarajat: 45 000 UZS · Oziq-ovqat · Naqd · 22.12.2026 13:00'), findsOneWidget);
    expect(backend.called('POST /ai/pending-actions/a-1/confirm'), isEmpty);

    await tester.tap(find.text('Tasdiqlash'));
    await tester.pumpAndSettle();

    expect(backend.called('POST /ai/pending-actions/a-1/confirm'), hasLength(1));
    expect(backend.body('POST /ai/pending-actions/a-1/confirm'), isEmpty); // no edits → no overrides
    expect(find.text('Bajarildi'), findsOneWidget);
    expect(find.text('Tasdiqlash'), findsNothing);
  });

  testWidgets('the amount can be edited before confirming (sent as payload_overrides)', (tester) async {
    final backend = await pumpAssistant(tester, {
      ...chatWithProposal(),
      'POST /ai/pending-actions/a-1/confirm': (_) => (200, ok(actionJson('a-1', status: 'executed'))),
    }, at: Routes.assistantChat('conv-1'));

    await tester.tap(find.byTooltip('Taklifni tahrirlash'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '45\u00A0000'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '50000');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Summa: 50\u00A0000'), findsOneWidget);

    await tester.tap(find.text('Tasdiqlash'));
    await tester.pumpAndSettle();
    expect(backend.body('POST /ai/pending-actions/a-1/confirm'), {
      'payload_overrides': {'amount': '50000'},
    });
  });

  testWidgets('decline rejects it; an already decided proposal shows the server state', (tester) async {
    final backend = await pumpAssistant(tester, {
      ...chatWithProposal(),
      'POST /ai/pending-actions/a-1/reject': (_) => (409, apiError('CONFLICT', details: {'status': 'expired'})),
      'GET /ai/pending-actions/a-1': (_) => (200, ok(actionJson('a-1', status: 'expired'))),
    }, at: Routes.assistantChat('conv-1'));

    await tester.tap(find.text('Bekor qilish'));
    await tester.pumpAndSettle();

    expect(backend.called('POST /ai/pending-actions/a-1/reject'), hasLength(1));
    expect(find.text('Muddati o‘tdi'), findsOneWidget);
    expect(find.text('Tasdiqlash'), findsNothing);
  });

  testWidgets('a validation error on confirm keeps the card pending with the message', (tester) async {
    await pumpAssistant(tester, {
      ...chatWithProposal(),
      'POST /ai/pending-actions/a-1/confirm': (_) => (
        422,
        apiError(
          'VALIDATION_FAILED',
          fields: {
            'amount': ['Hamyonda mablag‘ yetarli emas.'],
          },
        ),
      ),
    }, at: Routes.assistantChat('conv-1'));

    await tester.tap(find.text('Tasdiqlash'));
    await tester.pumpAndSettle();

    expect(find.text('Hamyonda mablag‘ yetarli emas.'), findsOneWidget);
    expect(find.text('Tasdiqlash'), findsOneWidget);
  });

  testWidgets('daily limit: banner, the text is given back and the composer locks', (tester) async {
    await pumpAssistant(tester, {
      'GET /ai/usage': (_) => (200, usageOk(used: 4)),
      // Limits are found once the turn starts, so they arrive as an `error` event.
      send: (_) => (200, streamError('PLAN_LIMIT_REACHED', status: 403, details: {'limit': 'ai_messages_per_day', 'allowed': 5})),
    });

    await typeAndSend(tester, 'Salom');

    expect(find.textContaining('limiti tugadi'), findsOneWidget);
    expect(find.text('Bugun 5/5'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Salom');
    expect(field.enabled, isFalse);
  });

  testWidgets('provider down: bubble taken back, text kept for another try', (tester) async {
    var calls = 0;
    final backend = await pumpAssistant(tester, {
      // A plain JSON error before the stream opens is handled the same way.
      send: (_) => ++calls == 1 ? (503, apiError('SERVICE_UNAVAILABLE')) : (200, streamOk(messageJson('m-2', 'Endi ishlayapman.'))),
    });

    await typeAndSend(tester, 'Salom');
    expect(find.textContaining('AI hozir javob bera olmadi'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Salom');
    expect(find.byType(MessageBubble), findsNothing);

    await tester.tap(find.bySemanticsLabel('Yuborish'));
    await tester.pumpAndSettle();
    expect(backend.called(send), hasLength(2));
    expect(find.text('Endi ishlayapman.'), findsOneWidget);
    expect(find.textContaining('AI hozir javob bera olmadi'), findsNothing);
  });

  testWidgets('the reply appears while it is written; tools show a status; the saved turn replaces it', (tester) async {
    await pumpAssistant(tester, {
      send: (_) => (
        200,
        streamOk(
          messageJson('m-2', 'Bu oy 1 181 000 so‘m sarfladingiz.'),
          used: 1,
          before: [
            ('delta', {'text': 'Tekshiraman.'}),
            ('tool', {'name': 'get_spending_summary'}),
            ('round', {'round': 2}),
          ],
          gap: const Duration(milliseconds: 100),
        ),
      ),
    });

    await tester.enterText(find.byType(TextField), 'Xarajatlarim qancha?');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Yuborish'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Tekshiraman.'), findsOneWidget, reason: 'first words are on screen at once');

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Ma\'lumotlaringizni tekshiryapman…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100)); // new round: the preamble goes away
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Tekshiraman.'), findsNothing);
    expect(find.textContaining('Bu oy'), findsOneWidget, reason: 'the answer is being written');

    // A streaming bubble does not animate, so pumpAndSettle alone would not wait for the rest.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Bu oy 1 181 000 so‘m sarfladingiz.'), findsOneWidget);
    expect(find.byType(ThinkingBubble), findsNothing);
    expect(find.text('Bugun 1/5'), findsOneWidget);
  });

  testWidgets('connection lost mid-reply: nothing is resent, the chat is reloaded from the server', (tester) async {
    var loads = 0;
    final backend = await pumpAssistant(tester, {
      send: (_) => (
        200,
        sse([
          ('delta', {'text': 'Yarim '}),
        ], cut: true),
      ),
      // The server finished the turn although the client lost the connection.
      history: (_) {
        loads++;
        return (200, page([messageJson('m-2', 'Yarim javob tugadi.'), messageJson('m-1', 'Salom', role: 'user')]));
      },
    });

    await typeAndSend(tester, 'Salom');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(backend.called(send), hasLength(1));
    expect(loads, 1);
    expect(find.textContaining('Aloqa uzildi'), findsOneWidget);
    expect(find.text('Yarim javob tugadi.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty, reason: 'not offered for sending twice');
  });

  testWidgets('history: open a past chat, delete one', (tester) async {
    final backend = await pumpAssistant(tester, {
      'GET /ai/conversations': (_) => (
        200,
        page([
          {'id': 'conv-1', 'title': 'Tushlik xarajati', 'last_message_at': '2026-12-22T08:00:05Z'},
          {'id': 'conv-2', 'title': null, 'last_message_at': '2026-12-21T08:00:05Z'},
        ]),
      ),
      'DELETE /ai/conversations/conv-2': (_) => (200, ok(null)),
      ...chatWithProposal(),
    });

    await tester.tap(find.byTooltip('Suhbatlar'));
    await tester.pumpAndSettle();
    expect(find.text('Tushlik xarajati'), findsOneWidget);
    expect(find.text('Nomsiz suhbat'), findsOneWidget);

    await tester.tap(find.byTooltip('O‘chirish').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'O‘chirish'));
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /ai/conversations/conv-2'), hasLength(1));

    await tester.tap(find.text('Tushlik xarajati'));
    await tester.pumpAndSettle();
    expect(find.text('Bugun tushlikka 45 000 sarfladim'), findsOneWidget);
    expect(find.byType(ConversationsScreen), findsNothing);
  });

  test('only **bold** markup is rendered', () {
    const style = TextStyle(fontSize: 14);
    final span = richText('Jami: **1 250 000** so‘m', style);
    expect(span.toPlainText(), 'Jami: 1 250 000 so‘m');
    expect((span.children![1] as TextSpan).style!.fontWeight, FontWeight.w700);
    expect(richText('2 ** 3', style).toPlainText(), '2 ** 3');
    expect(richText('a **b** c **d', style).toPlainText(), 'a b c **d');
  });

  group('dictation', () {
    testWidgets('Pro: speech fills the input after what was typed; the user still sends it', (tester) async {
      final speech = _FakeSpeech();
      final backend = await pumpAssistant(
        tester,
        {'GET /subscription': (_) => _subscription(voice: true)},
        extra: [speechInputProvider.overrideWithValue(speech)],
      );
      await tester.enterText(find.byType(TextField), 'Eslatma:');
      await tester.tap(find.byTooltip('Ovoz bilan yozish'));
      await tester.pumpAndSettle();
      expect(speech.language, 'uz');
      expect(find.byTooltip('To‘xtatish'), findsOneWidget);

      speech.say('ertaga soat');
      await tester.pump();
      speech.say('ertaga soat 9 da uchrashuv');
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Eslatma: ertaga soat 9 da uchrashuv');
      expect(backend.called('POST /ai/conversations'), isEmpty, reason: 'nothing is sent by itself');

      await tester.tap(find.byTooltip('To‘xtatish'));
      await tester.pumpAndSettle();
      expect(speech.stops, 1);
      expect(find.byTooltip('Ovoz bilan yozish'), findsOneWidget);
      expect(backend.called('GET /subscription'), hasLength(1));

      await tester.tap(find.byTooltip('Ovoz bilan yozish'));
      await tester.pumpAndSettle();
      expect(backend.called('GET /subscription'), hasLength(1), reason: 'plan checked once per screen');
    });

    testWidgets('without Pro: upgrade message with a link to plans, no listening', (tester) async {
      final speech = _FakeSpeech();
      await pumpAssistant(
        tester,
        {'GET /subscription': (_) => _subscription(voice: false)},
        extra: [speechInputProvider.overrideWithValue(speech)],
      );
      await tester.tap(find.byTooltip('Ovoz bilan yozish'));
      await tester.pumpAndSettle();
      expect(find.text('Ovozli yordamchi Pro tarifida.'), findsOneWidget);
      expect(find.widgetWithText(SnackBarAction, 'Tariflar'), findsOneWidget);
      expect(speech.language, isNull);
    });

    testWidgets('refused microphone and a missing language are explained', (tester) async {
      final speech = _FakeSpeech()..problem = SpeechUnavailable.denied;
      await pumpAssistant(
        tester,
        {'GET /subscription': (_) => _subscription(voice: true)},
        extra: [speechInputProvider.overrideWithValue(speech)],
      );
      await tester.tap(find.byTooltip('Ovoz bilan yozish'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Mikrofonga ruxsat berilmagan'), findsOneWidget);
      expect(speech.language, isNull);

      speech
        ..problem = null
        ..hasLanguage = false;
      await tester.pump(const Duration(seconds: 5)); // the snack bar covers the composer until it goes
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ovoz bilan yozish'));
      await tester.pumpAndSettle();
      expect(find.textContaining('qurilma tili ishlatiladi'), findsOneWidget);
      expect(speech.language, 'uz', reason: 'still listens, in the device language');
    });

    testWidgets('no dictation button where it is not supported', (tester) async {
      await pumpAssistant(tester, const {}, extra: [speechInputSupportedProvider.overrideWithValue(false)]);
      expect(find.byTooltip('Ovoz bilan yozish'), findsNothing);
    });
  });

  group('read aloud', () {
    testWidgets('Pro: a reply is read on demand and stopped with the same button', (tester) async {
      final voice = _FakeVoice()..hasLanguage = false;
      final backend = await pumpAssistant(
        tester,
        {'GET /subscription': (_) => _subscription(voice: true), ...chatWithProposal()},
        at: Routes.assistantChat('conv-1'),
        extra: [speechOutputProvider.overrideWithValue(voice)],
      );
      expect(find.byTooltip('Ovoz chiqarib o‘qish'), findsOneWidget, reason: 'only under the reply, not the question');

      await tester.tap(find.byTooltip('Ovoz chiqarib o‘qish'));
      await tester.pumpAndSettle();
      expect(voice.spoken, ['Tushlik uchun 45 000 so‘mlik xarajatni tayyorladim. Tasdiqlaysizmi?']);
      expect(voice.language, 'uz');
      expect(find.textContaining('qurilma ovozida o‘qiladi'), findsOneWidget);

      await tester.tap(find.byTooltip('O‘qishni to‘xtatish'));
      await tester.pumpAndSettle();
      expect(voice.stops, 1);
      expect(find.byTooltip('Ovoz chiqarib o‘qish'), findsOneWidget);

      // Reading to the end gives the button back too.
      await tester.tap(find.byTooltip('Ovoz chiqarib o‘qish'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('O‘qishni to‘xtatish'), findsOneWidget);
      voice.finish();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ovoz chiqarib o‘qish'), findsOneWidget);
      expect(backend.called('GET /subscription'), hasLength(1));
    });

    testWidgets('without Pro: upgrade message, nothing is read', (tester) async {
      final voice = _FakeVoice();
      await pumpAssistant(
        tester,
        {'GET /subscription': (_) => _subscription(voice: false), ...chatWithProposal()},
        at: Routes.assistantChat('conv-1'),
        extra: [speechOutputProvider.overrideWithValue(voice)],
      );
      await tester.tap(find.byTooltip('Ovoz chiqarib o‘qish'));
      await tester.pumpAndSettle();
      expect(find.text('Ovozli yordamchi Pro tarifida.'), findsOneWidget);
      expect(voice.spoken, isEmpty);
    });

    testWidgets('a dictated question gets its reply read by itself; a typed one does not', (tester) async {
      final speech = _FakeSpeech();
      final voice = _FakeVoice();
      await pumpAssistant(
        tester,
        {
          'GET /subscription': (_) => _subscription(voice: true),
          send: (_) => (200, streamOk(messageJson('m-2', 'Naqd hamyonda **1 250 000** so‘m bor.'), used: 1)),
        },
        extra: [speechInputProvider.overrideWithValue(speech), speechOutputProvider.overrideWithValue(voice)],
      );
      await tester.tap(find.byTooltip('Ovoz bilan yozish'));
      await tester.pumpAndSettle();
      speech
        ..say('balansim qancha')
        ..finish();
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Yuborish'));
      await tester.pumpAndSettle();
      expect(voice.spoken, ['Naqd hamyonda **1 250 000** so‘m bor.']);
      expect(find.byTooltip('O‘qishni to‘xtatish'), findsOneWidget);

      voice.finish();
      await typeAndSend(tester, 'Rahmat');
      expect(voice.spoken, hasLength(1));
    });

    testWidgets('no read-aloud button where it is not supported', (tester) async {
      await pumpAssistant(
        tester,
        chatWithProposal(),
        at: Routes.assistantChat('conv-1'),
        extra: [speechOutputSupportedProvider.overrideWithValue(false)],
      );
      expect(find.byTooltip('Ovoz chiqarib o‘qish'), findsNothing);
    });

    test('spoken text drops markup and stays under the engine limit at a sentence end', () {
      expect(spokenText('Sizda **2** ta   vazifa\nbor.'), 'Sizda 2 ta vazifa bor.');
      final long = List.filled(400, 'Bu uzun gap.').join(' ');
      final out = spokenText(long);
      expect(out.length, lessThanOrEqualTo(speechMaxChars));
      expect(out, endsWith('gap.'));
    });
  });
}
