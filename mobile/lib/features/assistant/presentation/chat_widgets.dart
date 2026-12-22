import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../data/assistant_models.dart';
import 'action_card.dart';

/// One chat message; assistant replies carry their confirmation cards underneath and, when
/// [onSpeak] is given, a button that reads the reply aloud.
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, required this.onActionChanged, this.onSpeak, this.speaking = false});

  final ChatMessage message;
  final ValueChanged<PendingAction> onActionChanged;
  final VoidCallback? onSpeak;
  final bool speaking;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final user = message.isUser;
    final maxWidth = math.min(MediaQuery.sizeOf(context).width, NovaSpace.maxContentWidth) * 0.82;
    const radius = Radius.circular(NovaRadius.lg);

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: NovaSpace.l, vertical: NovaSpace.m),
      decoration: BoxDecoration(
        color: user ? NovaBrand.indigo : c.surface,
        border: user ? null : Border.all(color: c.border),
        borderRadius: BorderRadius.only(
          topLeft: radius,
          topRight: radius,
          bottomLeft: user ? radius : const Radius.circular(NovaRadius.sm / 2),
          bottomRight: user ? const Radius.circular(NovaRadius.sm / 2) : radius,
        ),
      ),
      child: SelectableText.rich(richText(message.content, text.bodyLarge!.copyWith(color: user ? Colors.white : c.textPrimary))),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: NovaSpace.m),
      child: Column(
        crossAxisAlignment: user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          bubble,
          if (onSpeak != null && !user && message.content.trim().isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              iconSize: 20,
              tooltip: speaking ? context.l10n.assistantSpeakStop : context.l10n.assistantSpeak,
              isSelected: speaking,
              color: c.textSecondary,
              icon: const Icon(Icons.volume_up_outlined),
              selectedIcon: const Icon(Icons.stop_circle_outlined, color: NovaBrand.indigo),
              onPressed: onSpeak,
            ),
          for (final action in message.actions)
            Padding(
              padding: const EdgeInsets.only(top: NovaSpace.s),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: ActionCard(key: ValueKey(action.id), action: action, onChanged: onActionChanged),
              ),
            ),
        ],
      ),
    );
  }
}

/// Replies are plain text; `**bold**` is the only markup kept (the prompt rules out tables).
@visibleForTesting
TextSpan richText(String content, TextStyle style) {
  final parts = content.split('**');
  if (parts.length < 3) return TextSpan(text: content, style: style);
  final bold = style.copyWith(fontWeight: FontWeight.w700);
  return TextSpan(
    style: style,
    children: [
      for (var i = 0; i < parts.length; i++)
        // An unmatched trailing "**" stays literal.
        if (i.isOdd && i == parts.length - 1) TextSpan(text: '**${parts[i]}') else TextSpan(text: parts[i], style: i.isOdd ? bold : null),
    ],
  );
}

class ThinkingBubble extends StatefulWidget {
  const ThinkingBubble({super.key, this.label});

  /// Defaults to "thinking".
  final String? label;

  @override
  State<ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<ThinkingBubble> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Static when the system asks for reduced motion.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    return Semantics(
      liveRegion: true,
      label: widget.label ?? context.l10n.assistantThinking,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: NovaSpace.m),
          padding: const EdgeInsets.symmetric(horizontal: NovaSpace.l, vertical: NovaSpace.m),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(NovaRadius.lg),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: Tween(begin: 0.35, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
                child: ShaderMask(
                  shaderCallback: NovaBrand.aurora.createShader,
                  child: const Icon(Icons.auto_awesome_rounded, size: 18, color: Colors.white),
                ),
              ),
              const SizedBox(width: NovaSpace.s),
              Text(
                widget.label ?? context.l10n.assistantThinking,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's messages vs the plan limit ("Bugun 3/5").
class UsagePill extends StatelessWidget {
  const UsagePill({super.key, required this.usage});

  final AiUsage usage;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final color = usage.exhausted ? c.error : c.textSecondary;
    return Center(
      child: Container(
        margin: const EdgeInsets.only(right: NovaSpace.xs),
        padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: 2),
        decoration: BoxDecoration(
          border: Border.all(color: usage.exhausted ? c.error : c.border),
          borderRadius: BorderRadius.circular(NovaRadius.full),
        ),
        child: Text(
          context.l10n.assistantUsage(usage.used, usage.limit!),
          style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color),
        ),
      ),
    );
  }
}

/// Empty chat: what the assistant can do, plus one-tap examples.
class AssistantWelcome extends StatelessWidget {
  const AssistantWelcome({super.key, required this.onSuggestion});

  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final suggestions = [l10n.assistantSuggestBalance, l10n.assistantSuggestSpending, l10n.assistantSuggestTask];
    return ListView(
      padding: const EdgeInsets.all(NovaSpace.screen),
      children: [
        const SizedBox(height: NovaSpace.x3),
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(gradient: NovaBrand.aurora, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(height: NovaSpace.l),
        Text(l10n.assistantEmptyTitle, style: text.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: NovaSpace.s),
        Text(
          l10n.assistantEmptyBody,
          style: text.bodyMedium!.copyWith(color: context.nova.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: NovaSpace.xl),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: NovaSpace.s,
          runSpacing: NovaSpace.s,
          children: [for (final s in suggestions) ActionChip(label: Text(s), onPressed: () => onSuggestion(s))],
        ),
      ],
    );
  }
}

/// Message field + send button. Enter sends on desktop/web; Shift+Enter adds a line.
class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.maxChars,
    required this.enabled,
    required this.onSend,
    this.onMic,
    this.listening = false,
  });

  final TextEditingController controller;
  final int maxChars;
  final bool enabled;
  final VoidCallback onSend;

  /// Dictation button (null = not offered, e.g. on the web).
  final VoidCallback? onMic;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    return Container(
      padding: const EdgeInsets.fromLTRB(NovaSpace.l, NovaSpace.s, NovaSpace.s, NovaSpace.s),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: CallbackShortcuts(
              bindings: {if (enabled) const SingleActivator(LogicalKeyboardKey.enter): onSend},
              child: TextField(
                controller: controller,
                enabled: enabled,
                minLines: 1,
                maxLines: 5,
                maxLength: maxChars,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: listening ? l10n.assistantListening : l10n.assistantInputHint,
                  counterText: '',
                  isDense: true,
                ),
              ),
            ),
          ),
          if (onMic != null)
            IconButton(
              tooltip: listening ? l10n.assistantVoiceStop : l10n.assistantVoiceStart,
              isSelected: listening,
              onPressed: enabled ? onMic : null,
              icon: const Icon(Icons.mic_none_rounded),
              selectedIcon: Icon(Icons.stop_circle_rounded, color: c.error),
            ),
          const SizedBox(width: NovaSpace.s),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final ready = enabled && controller.text.trim().isNotEmpty;
              return Semantics(
                button: true,
                enabled: ready,
                label: l10n.assistantSend,
                excludeSemantics: true,
                child: Material(
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: ready ? NovaBrand.aurora : null,
                      color: ready ? null : c.textTertiary.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: InkWell(
                      onTap: ready ? onSend : null,
                      child: Icon(Icons.arrow_upward_rounded, color: ready ? Colors.white : c.textTertiary),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
