import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_banner.dart';
import '../../core/widgets/nova_states.dart';
import '../account/data/account_repository.dart';
import 'data/assistant_models.dart';
import 'data/assistant_repository.dart';
import 'data/speech_input.dart';
import 'data/speech_output.dart';
import 'presentation/chat_widgets.dart';

/// AI chat. A new chat ([conversationId] null) is created on the server with the first message.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.conversationId});

  final String? conversationId;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  static const maxChars = 4000;

  final _input = TextEditingController();
  final _scroll = ScrollController();

  late String? _conversationId = widget.conversationId;

  /// Newest first (the list is reversed: index 0 sits at the bottom).
  List<ChatMessage> _messages = const [];
  String? _cursor;
  bool _loading = false;
  bool _loadingMore = false;
  Object? _loadError;

  bool _sending = false;
  String? _sendError;

  /// The reply as it streams in; empty = still thinking (or running tools: [_usingTools]).
  String _streamed = '';
  bool _usingTools = false;
  AiUsage? _usage;

  /// Dictation: the recognizer is filling the input; [_dictationBase] is the text typed before.
  bool _listening = false;
  String _dictationBase = '';
  bool? _voiceAllowed;
  late final SpeechInput _speech = ref.read(speechInputProvider);

  /// Read-aloud: the reply being read, and whether the next reply is read by itself (its question
  /// was dictated).
  String? _speakingId;
  bool _replyAloud = false;
  bool _speakLanguageWarned = false;
  late final SpeechOutput _voice = ref.read(speechOutputProvider);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
    if (_conversationId != null) _load();
  }

  Future<void> _toggleDictation() async {
    final speech = _speech;
    if (_listening) {
      await speech.stop();
      return;
    }
    final l10n = context.l10n;
    final languageCode = Localizations.localeOf(context).languageCode;
    try {
      if (!await _voicePlan()) return;
      await _stopSpeaking();
      final problem = await speech.prepare();
      if (!mounted) return;
      if (problem != null) {
        _snack(problem == SpeechUnavailable.denied ? l10n.voiceMicDenied : l10n.assistantVoiceUnavailable);
        return;
      }
      if (!await speech.supports(languageCode) && mounted) _snack(l10n.assistantVoiceLanguageMissing);
      if (!mounted) return;
      final base = _input.text.trimRight();
      setState(() {
        _listening = true;
        _replyAloud = true;
        _dictationBase = base.isEmpty ? '' : '$base ';
      });
      await speech.listen(
        languageCode: languageCode,
        onText: (words) {
          if (!mounted || !_listening) return;
          final text = '$_dictationBase$words';
          _input.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        },
        // Only while still listening: send and dispose clear the flag before cancelling.
        onDone: () {
          if (mounted && _listening) setState(() => _listening = false);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _listening = false);
      _snack(NovaErrorState.messageFor(context, e));
    }
  }

  /// Voice (dictation and read-aloud) is a Pro feature (plan.features.voice); checked once per
  /// screen. Shows the upgrade hint when it is not in the plan.
  Future<bool> _voicePlan() async {
    _voiceAllowed ??= (await ref.read(accountRepositoryProvider).subscription()).plan.features['voice'] ?? false;
    if (!mounted) return false;
    if (_voiceAllowed != true) {
      final l10n = context.l10n;
      _snack(
        l10n.assistantVoiceUpgrade,
        action: SnackBarAction(label: l10n.plansTitle, onPressed: () => context.push(Routes.plans)),
      );
      return false;
    }
    return true;
  }

  /// Starts reading [message] aloud, or stops it when it is the one being read.
  Future<void> _toggleSpeak(ChatMessage message) async {
    if (_speakingId == message.id) return _stopSpeaking();
    final languageCode = Localizations.localeOf(context).languageCode;
    try {
      if (!await _voicePlan()) return;
      if (!_speakLanguageWarned && !await _voice.supports(languageCode)) {
        _speakLanguageWarned = true;
        if (mounted) _snack(context.l10n.assistantSpeakLanguageMissing);
      }
      if (!mounted) return;
      setState(() => _speakingId = message.id);
      await _voice.speak(
        message.content,
        languageCode: languageCode,
        onDone: () {
          if (mounted && _speakingId == message.id) setState(() => _speakingId = null);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _speakingId = null);
      _snack(NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _stopSpeaking() async {
    if (_speakingId == null) return;
    setState(() => _speakingId = null);
    await _voice.stop();
  }

  void _snack(String message, {SnackBarAction? action}) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));

  @override
  void dispose() {
    if (_listening) {
      _listening = false;
      _speech.cancel();
    }
    if (_speakingId != null) {
      _speakingId = null;
      _voice.stop();
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final page = await ref.read(assistantRepositoryProvider).messages(_conversationId!);
      if (!mounted) return;
      setState(() {
        _messages = page.items;
        _cursor = page.nextCursor;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Older messages when scrolled near the top.
  Future<void> _maybeLoadMore() async {
    if (_cursor == null || _loadingMore || _scroll.position.extentAfter > 300) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(assistantRepositoryProvider).messages(_conversationId!, cursor: _cursor);
      if (!mounted) return;
      setState(() {
        _messages = [..._messages, ...page.items];
        _cursor = page.nextCursor;
      });
    } catch (_) {
      // Stays where it is; the next scroll tries again.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    if (_listening) {
      _listening = false;
      await _speech.cancel();
    }
    // A dictated question gets its reply read aloud; a suggestion or typed text does not.
    final aloud = _replyAloud && preset == null;
    _replyAloud = false;
    await _stopSpeaking();
    final repo = ref.read(assistantRepositoryProvider);
    final now = DateTime.now();
    final local = ChatMessage(id: 'local-${now.microsecondsSinceEpoch}', isUser: true, content: text, createdAt: now);
    setState(() {
      _sending = true;
      _sendError = null;
      _messages = [local, ..._messages];
    });
    _input.clear();

    var heard = false; // the server answered at least once: the turn is running there
    try {
      final id = _conversationId ?? (await repo.create()).id;
      _conversationId = id;
      SendResult? result;
      await for (final event in repo.sendStream(id, text)) {
        if (!mounted) return;
        heard = true;
        switch (event) {
          case TurnText(:final text):
            setState(() {
              _streamed += text;
              _usingTools = false;
            });
          case TurnTool():
            // The preamble ("let me check") gives way to a status until the next round writes.
            setState(() {
              _streamed = '';
              _usingTools = true;
            });
          case TurnNewRound():
            setState(() => _streamed = '');
          case TurnDone(result: final done):
            result = done;
        }
      }
      if (!mounted || result == null) return;
      final done = result;
      setState(() {
        _messages = [done.reply, local, ..._messages.skip(1)];
        _usage = done.usage;
      });
      ref.invalidate(conversationsProvider);
      if (aloud && _speakOn) unawaited(_toggleSpeak(done.reply));
    } on ApiException catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      if (heard && e.kind == ApiErrorKind.network) {
        // Cut off mid-reply: the server may well have finished. Show what it saved instead of
        // offering to send the same message twice.
        setState(() => _sendError = l10n.assistantConnectionLost);
        await _load();
        return;
      }
      setState(() {
        // The server keeps nothing of a failed turn: take the bubble back and give the text back.
        _messages = _messages.where((m) => !identical(m, local)).toList();
        if (_input.text.isEmpty) _input.text = text;
        if (e.code == 'PLAN_LIMIT_REACHED') {
          _sendError = l10n.assistantLimitReached;
          final allowed = (e.details['allowed'] as num?)?.toInt();
          if (allowed != null) _usage = AiUsage(used: allowed, limit: allowed);
        } else if (e.kind case ApiErrorKind.server || ApiErrorKind.rateLimited || ApiErrorKind.network) {
          _sendError = l10n.assistantUnavailable;
        } else {
          _sendError = NovaErrorState.messageFor(context, e);
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _streamed = '';
          _usingTools = false;
        });
      }
    }
  }

  Future<void> _openHistory() async {
    final id = await context.push<String>(Routes.assistantHistory);
    if (id != null && id != _conversationId && mounted) context.pushReplacement(Routes.assistantChat(id));
  }

  void _updateAction(PendingAction action) {
    setState(() => _messages = [for (final m in _messages) m.actions.any((a) => a.id == action.id) ? m.withAction(action) : m]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final usage = _usage ?? ref.watch(aiUsageProvider).value;
    final exhausted = usage?.exhausted ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              shaderCallback: NovaBrand.aurora.createShader,
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
            ),
            const SizedBox(width: NovaSpace.s),
            Flexible(child: Text(l10n.aiAssistant, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          if (usage?.limit != null) UsagePill(usage: usage!),
          IconButton(tooltip: l10n.assistantHistory, icon: const Icon(Icons.history_rounded), onPressed: _openHistory),
          IconButton(
            tooltip: l10n.assistantNewChat,
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: _conversationId == null && _messages.isEmpty ? null : () => context.pushReplacement(Routes.assistant),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: _body()),
            if (_sendError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(NovaSpace.l, NovaSpace.s, NovaSpace.l, 0),
                child: NovaBanner(text: _sendError!),
              ),
            Composer(
              controller: _input,
              maxChars: maxChars,
              enabled: !_sending && !exhausted,
              onSend: _send,
              listening: _listening,
              onMic: ref.watch(speechInputSupportedProvider) ? _toggleDictation : null,
            ),
          ],
        ),
      ),
    );
  }

  bool get _speakOn => ref.read(speechOutputSupportedProvider);

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_loadError != null) return NovaErrorState(error: _loadError!, onRetry: _load);
    if (_messages.isEmpty && !_sending) return AssistantWelcome(onSuggestion: _send);

    final extra = (_sending ? 1 : 0) + (_loadingMore ? 1 : 0);
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(NovaSpace.l, NovaSpace.l, NovaSpace.l, NovaSpace.s),
      itemCount: _messages.length + extra,
      itemBuilder: (context, i) {
        if (_sending && i == 0) {
          return _streamed.isEmpty
              ? ThinkingBubble(label: _usingTools ? context.l10n.assistantUsingTools : null)
              : MessageBubble(
                  key: const ValueKey('streaming'),
                  message: ChatMessage(id: 'streaming', isUser: false, content: _streamed, createdAt: DateTime.now()),
                  onActionChanged: _updateAction,
                );
        }
        final index = i - (_sending ? 1 : 0);
        if (index >= _messages.length) {
          return const Padding(
            padding: EdgeInsets.all(NovaSpace.l),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final message = _messages[index];
        return MessageBubble(
          key: ValueKey(message.id),
          message: message,
          onActionChanged: _updateAction,
          speaking: _speakingId == message.id,
          onSpeak: _speakOn && !message.isUser ? () => _toggleSpeak(message) : null,
        );
      },
    );
  }
}
