import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

/// A file chosen or recorded on the device, ready for [MemoryRepository.uploadFile].
class PickedNoteFile {
  const PickedNoteFile({required this.bytes, required this.name});

  final List<int> bytes;
  final String name;
}

/// Extensions offered in the picker; the server still checks the content itself.
const noteDocumentExtensions = [
  'pdf', 'txt', 'csv', 'md', 'doc', 'docx', 'xls', 'xlsx', 'odt', 'ods', 'jpg', 'jpeg', 'png', 'webp', 'heic', //
  'm4a', 'mp3', 'aac', 'ogg', 'opus', 'wav',
];

/// Opens the system file picker; null when the user cancels. Replaced in tests.
final noteFilePickerProvider = Provider<Future<PickedNoteFile?> Function()>(
  (ref) => () async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: noteDocumentExtensions);
    if (files.isEmpty) return null;
    return PickedNoteFile(bytes: await files.first.readAsBytes(), name: files.first.name);
  },
);

/// Voice note recording. One recording at a time; [stop] returns the finished file.
abstract class VoiceRecorder {
  /// Asks for the microphone if needed; false when the user refuses.
  Future<bool> requestPermission();

  Future<void> start();

  Future<PickedNoteFile?> stop();

  Future<void> cancel();

  /// Input level 0..1 for the meter while recording.
  Stream<double> get level;

  void dispose();
}

/// Recording works in the mobile apps; the web build offers documents only.
final voiceRecordingSupportedProvider = Provider<bool>((ref) => !kIsWeb);

final voiceRecorderProvider = Provider.autoDispose<VoiceRecorder>((ref) {
  final recorder = _DeviceVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});

class _DeviceVoiceRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();
  String? _path;

  @override
  Future<bool> requestPermission() => _recorder.hasPermission();

  @override
  Future<void> start() async {
    final dir = await getTemporaryDirectory();
    _path = '${dir.path}/nova-voice-${const Uuid().v4()}.m4a';
    // AAC in MP4: small, plays everywhere. Mono speech quality is enough for notes.
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1, sampleRate: 22050, bitRate: 48000), path: _path!);
  }

  @override
  Future<PickedNoteFile?> stop() async {
    final path = await _recorder.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    await file.delete(); // the server copy is the only one kept
    return bytes.isEmpty ? null : PickedNoteFile(bytes: bytes, name: 'voice.m4a');
  }

  @override
  Future<void> cancel() async {
    await _recorder.cancel();
    _path = null;
  }

  @override
  Stream<double> get level => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 120))
      // dBFS (about -60..0) to 0..1.
      .map((a) => ((a.current + 60) / 60).clamp(0.0, 1.0));

  @override
  void dispose() => _recorder.dispose();
}
