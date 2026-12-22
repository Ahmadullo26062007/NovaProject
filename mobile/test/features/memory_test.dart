import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/account/profile_screen.dart' show externalUrlLauncherProvider;
import 'package:nova/features/memory/data/memory_models.dart';
import 'package:nova/features/memory/data/note_capture.dart';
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
  Map<String, Object?>? file,
}) => {
  'id': id,
  'type': type,
  'title': title,
  'content': content,
  'url': url,
  'file': file,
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

Future<FakeBackend> pumpMemory(
  WidgetTester tester,
  Map<String, Handler> routes, {
  String at = Routes.memory,
  List<Override> extra = const [],
}) async {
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
        ...extra,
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
    await tester.tap(find.text('Matn yoki havola'));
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

  group('voice and document notes', () {
    final voice = noteJson('v1', type: 'voice', file: {'mime_type': 'audio/mp4', 'size_bytes': 1536000});
    final doc = noteJson('d1', type: 'document', title: 'Shartnoma', file: {'mime_type': 'application/pdf', 'size_bytes': 2048});

    Map<String, Handler> routes({Map<String, Object?>? created}) => {
      'GET /notes': (_) => _notes([voice, doc]),
      'POST /notes/files': (o) => (201, ok(created ?? doc)),
      'GET /notes/v1': (_) => (200, ok(voice)),
      'GET /notes/d1': (_) => (200, ok(doc)),
      'GET /notes/v1/file': (_) =>
          (200, ok({'url': 'http://api.test/api/v1/notes/v1/file/download?signature=s', 'mime_type': 'audio/mp4'})),
      'GET /notes/d1/file': (_) =>
          (200, ok({'url': 'http://api.test/api/v1/notes/d1/file/download?signature=s', 'mime_type': 'application/pdf'})),
    };

    Map<String, String> fields(FakeBackend backend) => {
      for (final f in (backend.called('POST /notes/files').single.data as FormData).fields) f.key: f.value,
    };

    test('file info and sizes', () {
      final note = Note.fromJson(voice);
      expect(note.hasFile, isTrue);
      expect(note.file!.mimeType, 'audio/mp4');
      expect(Note.fromJson(_sample[0]).file, isNull);
      expect(formatFileSize(1536000, 'uz'), '1,5 MB');
      expect(formatFileSize(1536000, 'en'), '1.5 MB');
      expect(formatFileSize(2048, 'uz'), '2 KB');
      expect(formatFileSize(512, 'ru'), '512 B');
    });

    testWidgets('list shows type icons and sizes; a document opens via its signed link', (tester) async {
      final opened = <Uri>[];
      await pumpMemory(
        tester,
        routes(),
        extra: [
          externalUrlLauncherProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
      );
      expect(find.text('Ovozli qayd'), findsOneWidget, reason: 'untitled voice note gets the type as heading');
      expect(find.text('1,5 MB'), findsOneWidget);
      expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
      expect(find.byIcon(Icons.description_outlined), findsOneWidget);

      await tester.tap(find.text('Shartnoma'));
      await tester.pumpAndSettle();
      expect(find.text('Hujjat'), findsOneWidget);
      expect(find.text('Izoh'), findsOneWidget, reason: 'file notes are captioned, not written');
      await tester.tap(find.text('Ochish'));
      await tester.pumpAndSettle();
      expect(opened.single.path, '/api/v1/notes/d1/file/download');
    });

    testWidgets('pick a document: uploaded as a document, then opened for editing', (tester) async {
      final backend = await pumpMemory(
        tester,
        routes(),
        extra: [
          noteFilePickerProvider.overrideWithValue(() async => const PickedNoteFile(bytes: [37, 80, 68, 70], name: 'shartnoma.pdf')),
        ],
      );
      await tester.tap(find.text('Yangi qayd'));
      await tester.pumpAndSettle();
      expect(find.text('Matn yoki havola'), findsOneWidget);
      await tester.tap(find.text('Hujjat yoki rasm'));
      await tester.pumpAndSettle();

      final f = fields(backend);
      expect(f['kind'], 'document');
      expect(f['id'], isNotEmpty);
      final upload = (backend.called('POST /notes/files').single.data as FormData).files.single;
      expect(upload.key, 'file');
      expect(upload.value.filename, 'shartnoma.pdf');
      expect(find.text('Ochish'), findsOneWidget, reason: 'the new note is open');
      expect(find.text('Yuklanmoqda…'), findsNothing);
    });

    testWidgets('record a voice note: permission, stop and save, uploaded as voice', (tester) async {
      final recorder = _FakeRecorder();
      final backend = await pumpMemory(tester, routes(created: voice), extra: [voiceRecorderProvider.overrideWithValue(recorder)]);
      await tester.tap(find.text('Yangi qayd'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ovozli qayd').last); // the list also shows an untitled voice note
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Yozilmoqda'), findsOneWidget);
      expect(recorder.started, isTrue);

      await tester.tap(find.text('Tugatish va saqlash'));
      await tester.pumpAndSettle();
      expect(fields(backend)['kind'], 'voice');
      expect(find.text('Tinglash'), findsOneWidget);
    });

    testWidgets('cancel, refused microphone and oversized files upload nothing', (tester) async {
      final recorder = _FakeRecorder();
      var big = false;
      final backend = await pumpMemory(
        tester,
        routes(),
        extra: [
          voiceRecorderProvider.overrideWithValue(recorder),
          noteFilePickerProvider.overrideWithValue(
            () async => big ? PickedNoteFile(bytes: List.filled(20 * 1024 * 1024 + 1, 0), name: 'katta.pdf') : null,
          ),
        ],
      );
      Future<void> choose(String option) async {
        await tester.tap(find.text('Yangi qayd'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      await choose('Ovozli qayd');
      await tester.tap(find.text('Bekor qilish'));
      await tester.pumpAndSettle();
      expect(recorder.cancelled, isTrue);

      recorder.allow = false;
      await choose('Ovozli qayd');
      await tester.pumpAndSettle();
      expect(find.textContaining('Mikrofonga ruxsat berilmagan'), findsOneWidget);

      await choose('Hujjat yoki rasm'); // picker cancelled
      await tester.pumpAndSettle();
      big = true;
      await choose('Hujjat yoki rasm');
      await tester.pumpAndSettle();
      expect(find.text('Fayl 20 MB dan katta bo‘lmasligi kerak'), findsOneWidget);
      expect(backend.called('POST /notes/files'), isEmpty);
    });
  });
}

class _FakeRecorder implements VoiceRecorder {
  bool allow = true;
  bool started = false;
  bool cancelled = false;
  final _levels = StreamController<double>.broadcast();

  @override
  Future<bool> requestPermission() async => allow;

  @override
  Future<void> start() async => started = true;

  @override
  Future<PickedNoteFile?> stop() async => const PickedNoteFile(bytes: [0, 0, 0, 24, 102, 116, 121, 112], name: 'voice.m4a');

  @override
  Future<void> cancel() async => cancelled = true;

  @override
  Stream<double> get level => _levels.stream;

  @override
  void dispose() {}
}
