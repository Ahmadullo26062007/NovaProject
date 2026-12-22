import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reads assistant replies aloud with the phone's own text-to-speech engine. The text never leaves
/// the device for this; nothing is sent to NOVA's server.
abstract class SpeechOutput {
  /// Whether the engine has a voice for [languageCode] (uz, ru, en). When it does not, the device's
  /// default voice reads the text.
  Future<bool> supports(String languageCode);

  /// Starts reading [text], stopping anything already being read. [onDone] runs once reading ends
  /// (finished, [stop]ped or failed).
  Future<void> speak(String text, {required String languageCode, required VoidCallback onDone});

  Future<void> stop();
}

/// Android's engine rejects longer input (TextToSpeech.getMaxSpeechInputLength() is 4000).
const speechMaxChars = 3900;

/// Reply text as it should be heard: markup dropped, cut at a sentence end when too long.
@visibleForTesting
String spokenText(String content) {
  final plain = content.replaceAll('**', '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (plain.length <= speechMaxChars) return plain;
  final cut = plain.substring(0, speechMaxChars);
  final end = cut.lastIndexOf(RegExp(r'[.!?…]\s'));
  return end > speechMaxChars ~/ 2 ? cut.substring(0, end + 1) : cut;
}

final speechOutputSupportedProvider = Provider<bool>((ref) => !kIsWeb);

final speechOutputProvider = Provider<SpeechOutput>((ref) {
  final output = _DeviceSpeechOutput();
  ref.onDispose(output.stop);
  return output;
});

class _DeviceSpeechOutput implements SpeechOutput {
  _DeviceSpeechOutput() {
    _tts
      ..setStartHandler(() => _staleCancel = false)
      ..setCompletionHandler(_finish)
      ..setCancelHandler(() {
        // The cancel of a reply replaced by [speak] can arrive after the new one has started.
        if (_staleCancel) {
          _staleCancel = false;
          return;
        }
        _finish();
      })
      ..setErrorHandler((_) => _finish());
  }

  final _tts = FlutterTts();
  VoidCallback? _onDone;
  bool _staleCancel = false;
  List<String>? _languages;

  void _finish() {
    final done = _onDone;
    _onDone = null;
    done?.call();
  }

  Future<String?> _languageFor(String languageCode) async {
    _languages ??= [for (final l in (await _tts.getLanguages as List? ?? const [])) '$l'];
    for (final l in _languages!) {
      final id = l.replaceAll('_', '-').toLowerCase();
      if (id == languageCode || id.startsWith('$languageCode-')) return l;
    }
    return null;
  }

  @override
  Future<bool> supports(String languageCode) async => await _languageFor(languageCode) != null;

  @override
  Future<void> speak(String text, {required String languageCode, required VoidCallback onDone}) async {
    if (_onDone != null) {
      _staleCancel = true;
      await stop();
    }
    _onDone = onDone;
    final language = await _languageFor(languageCode);
    if (language != null) await _tts.setLanguage(language);
    final ok = await _tts.speak(spokenText(text));
    if (ok != 1) _finish();
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
    _finish();
  }
}
