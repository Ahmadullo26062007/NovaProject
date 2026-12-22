import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_sheets.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/memory_repository.dart';
import '../data/note_capture.dart';

/// Server limit (nova.memory.files.max_kb); checked here too so nobody waits for a doomed upload.
const noteFileMaxBytes = 20 * 1024 * 1024;

/// Longest voice note; the recording stops and is kept when it is reached.
const voiceNoteMaxDuration = Duration(minutes: 10);

/// "New note" choices: text/link editor, a document from the device, or a voice recording.
Future<void> showNoteCreateSheet(BuildContext context, WidgetRef ref) {
  final l10n = context.l10n;
  final entries = <(IconData, String, Future<void> Function())>[
    (Icons.notes_rounded, l10n.noteNewText, () => context.push(Routes.noteNew)),
    (Icons.description_outlined, l10n.noteNewDocument, () => _pickDocument(context, ref)),
    if (ref.read(voiceRecordingSupportedProvider)) (Icons.mic_none_rounded, l10n.noteNewVoice, () => _recordVoice(context, ref)),
  ];
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NovaSpace.l, 0, NovaSpace.l, NovaSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: NovaSpace.s),
              child: Text(l10n.memoryNew, style: Theme.of(sheetContext).textTheme.headlineSmall),
            ),
            for (final (icon, label, action) in entries)
              ListTile(
                leading: Icon(icon, color: NovaBrand.indigo),
                title: Text(label),
                trailing: const Icon(Icons.chevron_right_rounded),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NovaRadius.md)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  action();
                },
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _pickDocument(BuildContext context, WidgetRef ref) async {
  final PickedNoteFile? file;
  try {
    file = await ref.read(noteFilePickerProvider)();
  } catch (e) {
    if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    return;
  }
  if (file == null || !context.mounted) return;
  await uploadNoteFile(context, ref, file, kind: 'document');
}

Future<void> _recordVoice(BuildContext context, WidgetRef ref) async {
  final file = await showModalBottomSheet<PickedNoteFile>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => const VoiceRecorderSheet(),
  );
  if (file == null || !context.mounted) return;
  await uploadNoteFile(context, ref, file, kind: 'voice');
}

/// Uploads behind a blocking progress dialog, then opens the new note (title, tags, caption).
Future<void> uploadNoteFile(BuildContext context, WidgetRef ref, PickedNoteFile file, {required String kind}) async {
  final l10n = context.l10n;
  if (file.bytes.length > noteFileMaxBytes) {
    showSnack(context, l10n.noteFileTooBig('20 MB'));
    return;
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
              const SizedBox(width: NovaSpace.l),
              Expanded(child: Text(l10n.noteUploading)),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    final note = await ref
        .read(memoryRepositoryProvider)
        .uploadFile(id: const Uuid().v7(), bytes: file.bytes, filename: file.name, kind: kind);
    navigator.pop();
    ref
      ..invalidate(notesProvider)
      ..invalidate(noteTagsProvider);
    if (context.mounted) unawaited(context.push(Routes.note(note.id)));
  } catch (e) {
    navigator.pop();
    if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
  }
}

/// Records one voice note: timer, input level, cancel or save. Pops with the file (or null).
class VoiceRecorderSheet extends ConsumerStatefulWidget {
  const VoiceRecorderSheet({super.key});

  @override
  ConsumerState<VoiceRecorderSheet> createState() => _VoiceRecorderSheetState();
}

class _VoiceRecorderSheetState extends ConsumerState<VoiceRecorderSheet> {
  late final VoiceRecorder _recorder = ref.read(voiceRecorderProvider);
  final _elapsed = Stopwatch();
  Timer? _ticker;
  StreamSubscription<double>? _levels;
  double _level = 0;
  bool _recording = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    // After the first frame: _begin reads localizations from the context.
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  Future<void> _begin() async {
    final l10n = context.l10n;
    try {
      if (!await _recorder.requestPermission()) {
        _close(null, message: l10n.voiceMicDenied);
        return;
      }
      await _recorder.start();
    } catch (e) {
      if (mounted) _close(null, message: NovaErrorState.messageFor(context, e));
      return;
    }
    if (!mounted) {
      unawaited(_recorder.cancel());
      return;
    }
    _elapsed.start();
    _levels = _recorder.level.listen((v) => setState(() => _level = v));
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_elapsed.elapsed >= voiceNoteMaxDuration) {
        _save();
      } else {
        setState(() {});
      }
    });
    setState(() => _recording = true);
  }

  void _stopTimers() {
    _elapsed.stop();
    _ticker?.cancel();
    _levels?.cancel();
  }

  Future<void> _save() async {
    if (_finishing) return;
    final l10n = context.l10n;
    setState(() => _finishing = true);
    _stopTimers();
    try {
      final file = await _recorder.stop();
      _close(file, message: file == null ? l10n.voiceEmpty : null);
    } catch (e) {
      if (mounted) _close(null, message: NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _cancel() async {
    if (_finishing) return;
    _finishing = true;
    _stopTimers();
    try {
      await _recorder.cancel();
    } finally {
      _close(null);
    }
  }

  void _close(PickedNoteFile? file, {String? message}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop(file);
    if (message != null) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }

  static String _clock(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NovaSpace.l, NovaSpace.l, NovaSpace.l, NovaSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.fiber_manual_record_rounded, size: 14, color: _recording ? c.error : c.textTertiary),
                const SizedBox(width: NovaSpace.s),
                Text(l10n.voiceRecording, style: text.titleMedium),
              ],
            ),
            const SizedBox(height: NovaSpace.m),
            Text(
              _clock(_elapsed.elapsed),
              style: text.displaySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              semanticsLabel: _clock(_elapsed.elapsed),
            ),
            const SizedBox(height: NovaSpace.m),
            ClipRRect(
              borderRadius: BorderRadius.circular(NovaRadius.sm),
              child: LinearProgressIndicator(value: _recording ? _level : 0, minHeight: 6),
            ),
            const SizedBox(height: NovaSpace.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: _finishing ? null : _cancel, child: Text(l10n.cancel)),
                ),
                const SizedBox(width: NovaSpace.m),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _recording && !_finishing ? _save : null,
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(l10n.voiceSave),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
