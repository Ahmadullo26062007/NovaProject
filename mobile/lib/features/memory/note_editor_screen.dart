import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_banner.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/memory_models.dart';
import 'data/memory_repository.dart';

/// Creates a note (id == null) or opens one for reading and editing.
class NoteEditorScreen extends ConsumerWidget {
  const NoteEditorScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allows = ref.watch(notesProvider(null)).value?.planAllows ?? true;
    if (id == null) return _NoteEditor(note: null, allows: allows);
    return switch (ref.watch(noteProvider(id!))) {
      AsyncData(:final value) => _NoteEditor(key: ValueKey('${value.id}:${value.revision}'), note: value, allows: allows),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(),
        body: NovaErrorState(error: error, onRetry: () => ref.invalidate(noteProvider(id!))),
      ),
      _ => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _NoteEditor extends ConsumerStatefulWidget {
  const _NoteEditor({super.key, required this.note, required this.allows});

  final Note? note;
  final bool allows;

  @override
  ConsumerState<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends ConsumerState<_NoteEditor> {
  final _form = GlobalKey<FormState>();
  final _createId = const Uuid().v7();
  late final _title = TextEditingController(text: widget.note?.title);
  late final _content = TextEditingController(text: widget.note?.content);
  late final _url = TextEditingController(text: widget.note?.url);
  final _tagInput = TextEditingController();
  late NoteType _type = widget.note?.type ?? NoteType.text;
  late final List<String> _tags = [...?widget.note?.tags];
  late bool _pinned = widget.note?.isPinned ?? false;
  bool _saving = false;

  bool get _editable => widget.allows && (widget.note == null || widget.note!.type == NoteType.text || widget.note!.type == NoteType.link);

  @override
  void dispose() {
    for (final c in [_title, _content, _url, _tagInput]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addTag([String? raw]) {
    final tag = normalizeTag(raw ?? _tagInput.text);
    _tagInput.clear();
    if (tag.isEmpty || _tags.contains(tag) || _tags.length >= 10) return;
    setState(() => _tags.add(tag));
  }

  String? _validateBody(String? _) {
    if (_type == NoteType.text && _title.text.trim().isEmpty && _content.text.trim().isEmpty) return context.l10n.noteEmptyError;
    return null;
  }

  String? _validateUrl(String? value) {
    if (_type != NoteType.link) return null;
    final uri = Uri.tryParse(value?.trim() ?? '');
    final ok = uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
    return ok ? null : context.l10n.noteUrlInvalid;
  }

  Future<void> _save() async {
    if (_tagInput.text.trim().isNotEmpty) _addTag();
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(memoryRepositoryProvider);
    final input = NoteInput(type: _type, title: _title.text, content: _content.text, url: _url.text, tags: _tags, isPinned: _pinned);
    try {
      final note = widget.note;
      if (note == null) {
        await repo.create(input, id: _createId);
      } else {
        await repo.update(note.id, input, baseRevision: note.revision);
        ref.invalidate(noteProvider(note.id));
      }
      _refreshLists();
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await confirmDialog(context, title: l10n.noteDeleteTitle, message: l10n.noteDeleteBody);
    if (!ok || !mounted) return;
    try {
      await ref.read(memoryRepositoryProvider).delete(widget.note!.id);
      _refreshLists();
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  void _refreshLists() => ref
    ..invalidate(notesProvider)
    ..invalidate(noteTagsProvider)
    ..invalidate(noteSearchProvider);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final existing = widget.note;
    final editable = _editable;
    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? l10n.memoryNew : l10n.memoryTitle),
        actions: [
          if (editable)
            IconButton(
              tooltip: _pinned ? l10n.noteUnpin : l10n.notePin,
              isSelected: _pinned,
              icon: const Icon(Icons.push_pin_outlined),
              selectedIcon: const Icon(Icons.push_pin_rounded),
              onPressed: () => setState(() => _pinned = !_pinned),
            ),
          if (existing != null) IconButton(tooltip: l10n.delete, icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
        ],
      ),
      bottomNavigationBar: editable
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(NovaSpace.screen),
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.save),
                ),
              ),
            )
          : null,
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(NovaSpace.screen),
          children: [
            if (!widget.allows) ...[NovaBanner(text: l10n.memoryUpgrade, tone: NovaBannerTone.info), const SizedBox(height: NovaSpace.l)],
            if (existing == null) ...[
              SegmentedButton<NoteType>(
                segments: [
                  ButtonSegment(value: NoteType.text, icon: const Icon(Icons.notes_rounded), label: Text(l10n.noteTypeText)),
                  ButtonSegment(value: NoteType.link, icon: const Icon(Icons.link_rounded), label: Text(l10n.noteTypeLink)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: NovaSpace.l),
            ],
            if (_type == NoteType.link) ...[
              TextFormField(
                controller: _url,
                enabled: editable,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(labelText: l10n.noteUrlLabel, hintText: 'https://'),
                validator: _validateUrl,
              ),
              const SizedBox(height: NovaSpace.m),
            ],
            TextFormField(
              controller: _title,
              enabled: editable,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.noteTitleLabel, counterText: ''),
            ),
            const SizedBox(height: NovaSpace.m),
            TextFormField(
              controller: _content,
              enabled: editable,
              minLines: 6,
              maxLines: null,
              maxLength: 20000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.noteContentLabel, alignLabelWithHint: true, counterText: ''),
              validator: _validateBody,
            ),
            const SizedBox(height: NovaSpace.l),
            Wrap(
              spacing: NovaSpace.s,
              runSpacing: NovaSpace.s,
              children: [
                for (final t in _tags) InputChip(label: Text('#$t'), onDeleted: editable ? () => setState(() => _tags.remove(t)) : null),
              ],
            ),
            if (editable && _tags.length < 10) ...[
              const SizedBox(height: NovaSpace.s),
              TextField(
                controller: _tagInput,
                textInputAction: TextInputAction.done,
                onSubmitted: _addTag,
                decoration: InputDecoration(
                  labelText: l10n.noteTagsLabel,
                  prefixText: '#',
                  suffixIcon: IconButton(tooltip: l10n.noteTagAdd, icon: const Icon(Icons.add_rounded), onPressed: _addTag),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
