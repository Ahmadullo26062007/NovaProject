import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why dictation could not start.
enum SpeechUnavailable { denied, unsupported }

/// Dictation for the assistant: the phone's own speech recognizer turns speech into text in the
/// input field. Nothing is recorded or sent to NOVA's server — only the text the user then sends.
abstract class SpeechInput {
  /// Prepares the recognizer (asks for the microphone once). Null when ready.
  Future<SpeechUnavailable?> prepare();

  /// Whether the recognizer knows [languageCode] (uz, ru, en). When it does not, the device's
  /// default language is used.
  Future<bool> supports(String languageCode);

  /// Starts listening. [onText] gets the words so far; [onDone] runs once listening ends
  /// (silence, timeout, [stop] or an error).
  Future<void> listen({required String languageCode, required void Function(String text) onText, required VoidCallback onDone});

  Future<void> stop();

  Future<void> cancel();
}

/// The recognizer is in the mobile apps; the web build has no dictation button.
final speechInputSupportedProvider = Provider<bool>((ref) => !kIsWeb);

final speechInputProvider = Provider<SpeechInput>((ref) => _DeviceSpeechInput());

class _DeviceSpeechInput implements SpeechInput {
  final _speech = SpeechToText();
  VoidCallback? _onDone;
  List<LocaleName>? _locales;

  @override
  Future<SpeechUnavailable?> prepare() async {
    final ok = await _speech.initialize(
      onStatus: (status) {
        if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) _finish();
      },
      onError: (_) => _finish(),
    );
    if (ok) return null;
    return await _speech.hasPermission ? SpeechUnavailable.unsupported : SpeechUnavailable.denied;
  }

  void _finish() {
    final done = _onDone;
    _onDone = null;
    done?.call();
  }

  Future<String?> _localeFor(String languageCode) async {
    _locales ??= await _speech.locales();
    for (final l in _locales!) {
      final id = l.localeId.replaceAll('-', '_').toLowerCase();
      if (id == languageCode || id.startsWith('${languageCode}_')) return l.localeId;
    }
    return null;
  }

  @override
  Future<bool> supports(String languageCode) async => await _localeFor(languageCode) != null;

  @override
  Future<void> listen({required String languageCode, required void Function(String text) onText, required VoidCallback onDone}) async {
    _onDone = onDone;
    await _speech.listen(
      onResult: (r) => onText(r.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: await _localeFor(languageCode),
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(minutes: 1),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() async {
    await _speech.cancel();
    _finish();
  }
}
