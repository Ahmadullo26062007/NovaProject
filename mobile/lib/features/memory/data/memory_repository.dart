import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import 'memory_models.dart';

final memoryRepositoryProvider = Provider<MemoryRepository>((ref) => MemoryRepository(ref.watch(apiClientProvider)));

/// Notes, optionally filtered by a tag (null = all).
final notesProvider = FutureProvider.autoDispose.family<NoteList, String?>(
  (ref, tag) => ref.watch(memoryRepositoryProvider).list(tag: tag),
);

final noteProvider = FutureProvider.autoDispose.family<Note, String>((ref, id) => ref.watch(memoryRepositoryProvider).get(id));

final noteTagsProvider = FutureProvider.autoDispose<List<String>>((ref) => ref.watch(memoryRepositoryProvider).tags());

final noteSearchProvider = FutureProvider.autoDispose.family<List<NoteHit>, String>(
  (ref, query) => ref.watch(memoryRepositoryProvider).search(query),
);

class MemoryRepository {
  MemoryRepository(this._api);

  final ApiClient _api;

  Future<NoteList> list({String? tag}) async {
    final r = await _api.get('/notes', query: {'per_page': 50, 'filter[tag]': ?tag});
    final pagination = r.meta['pagination'];
    return NoteList(
      r.list.map(Note.fromJson).toList(),
      planAllows: r.meta['plan_allows'] != false,
      nextCursor: pagination is Map ? pagination['next_cursor'] as String? : null,
    );
  }

  Future<Note> get(String id) async => Note.fromJson((await _api.get('/notes/$id')).map);

  Future<List<String>> tags() async => [for (final t in (await _api.get('/notes/tags')).list) t['tag']! as String];

  Future<List<NoteHit>> search(String query) async =>
      (await _api.get('/notes/search', query: {'q': query})).list.map(NoteHit.fromJson).toList();

  Future<Note> create(NoteInput input, {required String id}) async =>
      Note.fromJson((await _api.post('/notes', body: {'id': id, ...input.toJson()})).map);

  Future<Note> update(String id, NoteInput input, {required int baseRevision}) async =>
      Note.fromJson((await _api.patch('/notes/$id', body: {...input.toJson(includeType: false), 'base_revision': baseRevision})).map);

  Future<Note> setPinned(String id, {required bool pinned}) async =>
      Note.fromJson((await _api.patch('/notes/$id', body: {'is_pinned': pinned})).map);

  Future<void> delete(String id) => _api.delete('/notes/$id');

  /// Voice recording or document. The server decides the note type from the file's content.
  Future<Note> uploadFile({
    required String id,
    required List<int> bytes,
    required String filename,
    String kind = 'document',
    String? title,
    String? content,
    List<String> tags = const [],
  }) async {
    final form = FormData()
      ..fields.add(MapEntry('id', id))
      ..fields.add(MapEntry('kind', kind))
      ..files.add(MapEntry('file', MultipartFile.fromBytes(bytes, filename: filename)));
    if (title != null && title.trim().isNotEmpty) form.fields.add(MapEntry('title', title.trim()));
    if (content != null && content.trim().isNotEmpty) form.fields.add(MapEntry('content', content.trim()));
    for (final t in tags) {
      form.fields.add(MapEntry('tags[]', t));
    }
    return Note.fromJson((await _api.upload('/notes/files', form)).map);
  }

  Future<NoteFileLink> fileLink(String id) async {
    final data = (await _api.get('/notes/$id/file')).map;
    return NoteFileLink(url: Uri.parse(data['url']! as String), mimeType: data['mime_type'] as String? ?? '');
  }
}
