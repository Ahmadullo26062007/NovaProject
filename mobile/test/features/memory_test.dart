import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/memory/data/memory_models.dart';
import 'package:nova/features/memory/memory_screen.dart';
import 'package:nova/features/memory/note_editor_screen.dart';

import '../helpers/fake_backend.dart';
import '../helpers/test_app.dart';

Map<String, Object?> noteJson(
  String id, {
  String? title,
  String? content,
  String type = 'text',
  String? url,
  List<String> tags = const [],
  bool pinned = false,
  int revision = 4,
}) => {
  'id': id,
  'type': type,
  'title': title,
  'content': content,
  'url': url,
  'tags': tags,
  'is_pinned': pinned,
  'revision': revision,
  'created_at': '2026-12-20T10:00:00+00:00',
  'updated_at': '2026-12-21T10:00:00+00:00',
  'deleted_at': null,
};

(int, Map<String, Object?>) _notes(List<Map<String, Object?>> items, {bool allows = true}) => (
  200,
  ok(items, {
    'plan_allows': allows,
    'pagination': {'next_cursor': null},
  }),
);

final _sample = [
  noteJson('n1', title: 'Wi-Fi paroli', content: 'Ofis tarmog‘i: Nova-5G', tags: ['uy'], pinned: true),
  noteJson('n2', type: 'link', url: 'https://flutter.dev/docs', tags: ['dev']),
  noteJson('n3', content: 'Onamga qo‘ng‘iroq qilish\nyakshanba kuni'),
];

Future<FakeBackend> pumpMemory(WidgetTester tester, Map<String, Handler> routes, {String at = Routes.memory}) async {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend({
    'GET /notes/tags': (_) => (
      200,
      ok([
        {'tag': 'uy', 'count': 1},
        {'tag': 'dev', 'count': 1},
      ]),
    ),
    ...routes,
  });
  final tokens = InMemoryTokenStorage('1|t');
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: Routes.memory,
        builder: (_, _) => const MemoryScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const NoteEditorScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) => NoteEditorScreen(id: s.pathParameters['id']),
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
      ],
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

void main() {
  group('golden', () {
    setUpAll(loadNovaFonts);

    testWidgets('memory list', (tester) async {
      await pumpMemory(tester, {'GET /notes': (_) => _notes(_sample)});
      await expectLater(find.byType(MemoryScreen), matchesGoldenFile('goldens/memory_list.png'));
    });
  });

  test('tags are normalized like the server does', () {
    expect(normalizeTag('  #O‘rik Bog‘i '), "o'rik-bog'i");
    expect(normalizeTag('##Dev'), 'dev');
    expect(Note.fromJson(noteJson('x', type: 'link', url: 'https://a.uz/b')).heading, 'a.uz');
    final untitled = Note.fromJson(noteJson('x', content: '\n Birinchi qator\nikkinchi'));
    expect(untitled.heading, 'Birinchi qator');
    expect(untitled.preview, 'ikkinchi');
    expect(Note.fromJson(noteJson('x', content: 'Yolg‘iz qator')).preview, isNull);
  });

  testWidgets('list, tag filter and search with snippets', (tester) async {
    final backend = await pumpMemory(tester, {
      'GET /notes': (o) => o.queryParameters['filter[tag]'] == 'dev' ? _notes([_sample[1]]) : _notes(_sample),
      'GET /notes/search': (o) => (
        200,
        ok(
          [
            {'note': _sample[2], 'match': 'keyword', 'snippet': '…qo‘ng‘iroq qilish yakshanba…'},
          ],
          {'mode': 'keyword'},
        ),
      ),
    });
    expect(find.text('Wi-Fi paroli'), findsOneWidget);
    expect(find.text('flutter.dev'), findsOneWidget);
    expect(find.text('Onamga qo‘ng‘iroq qilish'), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_rounded), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '#dev'));
    await tester.pumpAndSettle();
    expect(backend.called('GET /notes').last.queryParameters['filter[tag]'], 'dev');
    expect(find.text('Wi-Fi paroli'), findsNothing);

    await tester.enterText(find.byType(TextField), 'q');
    await tester.pump(const Duration(milliseconds: 400));
    expect(backend.called('GET /notes/search'), isEmpty, reason: 'one letter is not searched');

    await tester.enterText(find.byType(TextField), 'qo‘ng‘iroq');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'qo‘ng‘iroq yak');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(backend.called('GET /notes/search'), hasLength(1), reason: 'debounced');
    expect(backend.called('GET /notes/search').single.queryParameters['q'], 'qo‘ng‘iroq yak');
    expect(find.text('…qo‘ng‘iroq qilish yakshanba…'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing, reason: 'tag bar hidden while searching');
  });

  testWidgets('new link note: validation, tags and pin are sent', (tester) async {
    final backend = await pumpMemory(tester, {
      'GET /notes': (_) => _notes([]),
      'POST /notes': (o) => (201, ok(noteJson('n9', type: 'link', url: 'https://nova.uz'))),
    });
    expect(find.text('Hali qayd yo‘q'), findsOneWidget);
    await tester.tap(find.text('Yangi qayd'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Sarlavha yoki matn kiriting'), findsOneWidget);

    await tester.tap(find.text('Havola'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Havola'), 'nova.uz');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('To‘g‘ri havola kiriting (https://…)'), findsOneWidget);
    expect(backend.called('POST /notes'), isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Havola'), 'https://nova.uz');
    await tester.enterText(find.widgetWithText(TextField, 'Teg qo‘shish'), '#Ish Joyi');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('#ish-joyi'), findsOneWidget);
    await tester.tap(find.byTooltip('Tepaga qadash'));
    await tester.pump();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final body = backend.body('POST /notes');
    expect(body['id'], isA<String>());
    expect(body['type'], 'link');
    expect(body['url'], 'https://nova.uz');
    expect(body['title'], isNull);
    expect(body['tags'], ['ish-joyi']);
    expect(body['is_pinned'], isTrue);
    expect(find.byType(MemoryScreen), findsOneWidget, reason: 'back to the list');
  });

  testWidgets('edit sends base_revision; delete asks first', (tester) async {
    final backend = await pumpMemory(tester, {
      'GET /notes': (_) => _notes(_sample),
      'GET /notes/n1': (_) => (200, ok(_sample[0])),
      'PATCH /notes/n1': (o) => (200, ok(noteJson('n1', title: 'Wi-Fi', revision: 5))),
      'DELETE /notes/n1': (_) => (200, ok(null)),
    });
    await tester.tap(find.text('Wi-Fi paroli'));
    await tester.pumpAndSettle();
    expect(find.text('Ofis tarmog‘i: Nova-5G'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Sarlavha'), 'Wi-Fi');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    final body = backend.body('PATCH /notes/n1');
    expect(body['title'], 'Wi-Fi');
    expect(body['base_revision'], 4);
    expect(body.containsKey('type'), isFalse);
    expect(body['tags'], ['uy']);

    await tester.tap(find.text('Wi-Fi paroli'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('O‘chirish'));
    await tester.pumpAndSettle();
    expect(find.text('Qayd o‘chirilsinmi?'), findsOneWidget);
    await tester.tap(find.text('O‘chirish').last);
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /notes/n1'), hasLength(1));
  });

  testWidgets('without Pro: banner, read-only, no add button', (tester) async {
    await pumpMemory(tester, {'GET /notes': (_) => _notes(_sample, allows: false), 'GET /notes/n1': (_) => (200, ok(_sample[0]))});
    expect(find.textContaining('Xotira Pro tarifida'), findsOneWidget);
    expect(find.text('Yangi qayd'), findsNothing);
    await tester.tap(find.text('Wi-Fi paroli'));
    await tester.pumpAndSettle();
    expect(find.text('Saqlash'), findsNothing);
    expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Sarlavha')).enabled, isFalse);
    expect(find.byTooltip('O‘chirish'), findsOneWidget, reason: 'old notes can still be removed');
  });
}
