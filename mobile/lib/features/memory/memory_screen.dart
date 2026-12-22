import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_banner.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_states.dart';
import 'data/memory_models.dart';
import 'data/memory_repository.dart';
import 'presentation/note_capture_sheets.dart';

/// Memory (Pro): notes and links with tags and search. Without the plan old notes stay readable.
class MemoryScreen extends ConsumerStatefulWidget {
  const MemoryScreen({super.key});

  @override
  ConsumerState<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends ConsumerState<MemoryScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _tag;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  void _clearQuery() {
    _debounce?.cancel();
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notes = ref.watch(notesProvider(_tag));
    final allows = notes.value?.planAllows ?? true;
    final searching = _query.length >= 2;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.memoryTitle)),
      floatingActionButton: allows
          ? FloatingActionButton.extended(
              heroTag: 'memory-add',
              onPressed: () => showNoteCreateSheet(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.memoryNew),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.xs, NovaSpace.screen, NovaSpace.s),
            child: TextField(
              controller: _search,
              onChanged: _onQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.memorySearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(tooltip: l10n.cancel, icon: const Icon(Icons.close_rounded), onPressed: _clearQuery),
              ),
            ),
          ),
          if (!searching) _TagBar(selected: _tag, onSelected: (t) => setState(() => _tag = t)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref
                  ..invalidate(notesProvider)
                  ..invalidate(noteTagsProvider)
                  ..invalidate(noteSearchProvider);
                await ref.read(notesProvider(_tag).future);
              },
              child: searching ? _results() : _list(notes),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(AsyncValue<NoteList> notes) {
    final l10n = context.l10n;
    return switch (notes) {
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, 96),
        children: [
          if (!value.planAllows) ...[
            NovaBanner(
              text: l10n.memoryUpgrade,
              tone: NovaBannerTone.info,
              actionLabel: l10n.planSeePlans,
              onAction: () => context.push(Routes.plans),
            ),
            const SizedBox(height: NovaSpace.l),
          ],
          if (value.items.isEmpty)
            NovaEmptyState(icon: Icons.bookmark_outline_rounded, title: l10n.memoryEmptyTitle, message: l10n.memoryEmptyBody)
          else
            for (final n in value.items) ...[NoteTile(note: n), const SizedBox(height: NovaSpace.m)],
        ],
      ),
      AsyncError(:final error) => ListView(
        children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(notesProvider(_tag)))],
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _results() {
    final l10n = context.l10n;
    return switch (ref.watch(noteSearchProvider(_query))) {
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, 96),
        children: [
          if (value.isEmpty)
            NovaEmptyState(icon: Icons.search_off_rounded, title: l10n.memoryNoResults)
          else
            for (final hit in value) ...[NoteTile(note: hit.note, snippet: hit.snippet), const SizedBox(height: NovaSpace.m)],
        ],
      ),
      AsyncError(:final error) => ListView(
        children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(noteSearchProvider(_query)))],
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _TagBar extends ConsumerWidget {
  const _TagBar({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(noteTagsProvider).value ?? const <String>[];
    if (tags.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: NovaSpace.screen),
        children: [
          ChoiceChip(label: Text(context.l10n.memoryAll), selected: selected == null, onSelected: (_) => onSelected(null)),
          for (final t in tags) ...[
            const SizedBox(width: NovaSpace.s),
            ChoiceChip(label: Text('#$t'), selected: selected == t, onSelected: (on) => onSelected(on ? t : null)),
          ],
        ],
      ),
    );
  }
}

class NoteTile extends StatelessWidget {
  const NoteTile({super.key, required this.note, this.snippet});

  final Note note;

  /// Search excerpt shown instead of the note's start.
  final String? snippet;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final isLink = note.type == NoteType.link;
    final body = snippet ?? note.preview;
    final icon = switch (note.type) {
      NoteType.link => Icons.link_rounded,
      NoteType.voice => Icons.mic_none_rounded,
      NoteType.document => Icons.description_outlined,
      NoteType.text => Icons.notes_rounded,
    };
    final file = note.file;
    final heading = note.heading.isNotEmpty
        ? note.heading
        : (note.type == NoteType.voice ? context.l10n.noteTypeVoice : context.l10n.noteTypeDocument);
    return NovaCard(
      onTap: () => context.push(Routes.note(note.id)),
      padding: const EdgeInsets.all(NovaSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: c.textSecondary),
              const SizedBox(width: NovaSpace.s),
              Expanded(
                child: Text(heading, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
              ),
              if (file != null) ...[
                const SizedBox(width: NovaSpace.s),
                Text(
                  formatFileSize(file.sizeBytes, Localizations.localeOf(context).languageCode),
                  style: text.labelSmall?.copyWith(color: c.textTertiary),
                ),
                const SizedBox(width: NovaSpace.xs),
              ],
              if (note.isPinned)
                Icon(
                  Icons.push_pin_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                  semanticLabel: context.l10n.notePinned,
                ),
            ],
          ),
          if (isLink && note.linkHost != null && note.heading != note.linkHost) ...[
            const SizedBox(height: 2),
            Text(note.linkHost!, style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
          ],
          if (body != null && body.isNotEmpty) ...[
            const SizedBox(height: NovaSpace.xs),
            Text(
              body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          ],
          if (note.tags.isNotEmpty) ...[
            const SizedBox(height: NovaSpace.s),
            Wrap(
              spacing: NovaSpace.s,
              children: [
                for (final t in note.tags) Text('#$t', style: text.labelMedium?.copyWith(color: Theme.of(context).colorScheme.primary)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
