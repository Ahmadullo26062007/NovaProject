enum NoteType { text, link, voice, document }

NoteType _type(Object? v) => NoteType.values.firstWhere((t) => t.name == v, orElse: () => NoteType.text);

class Note {
  const Note({
    required this.id,
    required this.type,
    this.title,
    this.content,
    this.url,
    this.tags = const [],
    this.isPinned = false,
    this.revision = 0,
    this.updatedAt,
    this.file,
  });

  factory Note.fromJson(Map<String, Object?> j) => Note(
    id: j['id']! as String,
    type: _type(j['type']),
    title: j['title'] as String?,
    content: j['content'] as String?,
    url: j['url'] as String?,
    tags: [for (final t in (j['tags'] as List?) ?? const []) t as String],
    isPinned: j['is_pinned'] == true,
    revision: (j['revision'] as num?)?.toInt() ?? 0,
    updatedAt: DateTime.tryParse(j['updated_at'] as String? ?? '')?.toLocal(),
    file: j['file'] is Map ? NoteFile.fromJson((j['file']! as Map).cast<String, Object?>()) : null,
  );

  final String id;
  final NoteType type;
  final String? title;
  final String? content;
  final String? url;
  final List<String> tags;
  final bool isPinned;
  final int revision;
  final DateTime? updatedAt;

  /// Voice and document notes: the attached file (opened through [MemoryRepository.fileLink]).
  final NoteFile? file;

  bool get hasFile => file != null;

  /// What the list shows as the heading: title, else the first line, else the link host.
  String get heading {
    final t = title?.trim();
    if (t != null && t.isNotEmpty) return t;
    final first = content?.trim().split('\n').first.trim();
    if (first != null && first.isNotEmpty) return first;
    return linkHost ?? '';
  }

  /// Text under the heading: the content, minus the first line when that line is the heading.
  String? get preview {
    final body = content?.trim();
    if (body == null || body.isEmpty) return null;
    if ((title?.trim() ?? '').isNotEmpty) return body;
    final rest = body.split('\n').skip(1).join('\n').trim();
    return rest.isEmpty ? null : rest;
  }

  String? get linkHost => url == null ? null : Uri.tryParse(url!)?.host;
}

class NoteFile {
  const NoteFile({required this.mimeType, required this.sizeBytes});

  factory NoteFile.fromJson(Map<String, Object?> j) =>
      NoteFile(mimeType: j['mime_type'] as String? ?? 'application/octet-stream', sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0);

  final String mimeType;
  final int sizeBytes;
}

/// A short-lived link to a note's file (GET /notes/{id}/file).
class NoteFileLink {
  const NoteFileLink({required this.url, required this.mimeType});

  final Uri url;
  final String mimeType;
}

/// "1,2 MB" style size (decimal comma in uz/ru).
String formatFileSize(int bytes, String locale) {
  final comma = locale != 'en';
  String one(double v) {
    final s = v >= 10 ? v.round().toString() : v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
    return comma ? s.replaceAll('.', ',') : s;
  }

  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${one(bytes / 1024)} KB';
  return '${one(bytes / (1024 * 1024))} MB';
}

class NoteList {
  const NoteList(this.items, {required this.planAllows, this.nextCursor});

  final List<Note> items;
  final bool planAllows;
  final String? nextCursor;
}

class NoteHit {
  const NoteHit({required this.note, required this.snippet, required this.semantic});

  factory NoteHit.fromJson(Map<String, Object?> j) => NoteHit(
    note: Note.fromJson((j['note']! as Map).cast<String, Object?>()),
    snippet: j['snippet'] as String? ?? '',
    semantic: j['match'] == 'semantic',
  );

  final Note note;
  final String snippet;
  final bool semantic;
}

class NoteInput {
  const NoteInput({this.type = NoteType.text, this.title, this.content, this.url, this.tags = const [], this.isPinned});

  final NoteType type;
  final String? title;
  final String? content;
  final String? url;
  final List<String> tags;
  final bool? isPinned;

  static String? _clean(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();

  Map<String, Object?> toJson({bool includeType = true}) => {
    if (includeType) 'type': type.name,
    'title': _clean(title),
    'content': _clean(content),
    'url': type == NoteType.link ? _clean(url) : null,
    'tags': tags,
    'is_pinned': ?isPinned,
  };
}

/// Tag as the server stores it: no '#', lower case, one apostrophe form, dashes for spaces.
String normalizeTag(String raw) {
  var t = raw.trim();
  while (t.startsWith('#')) {
    t = t.substring(1);
  }
  t = t.toLowerCase().replaceAll(RegExp('[‘’ʻʼ`´]'), "'").trim().replaceAll(RegExp(r'\s+'), '-');
  return t.length > 30 ? t.substring(0, 30) : t;
}
