import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_logo.dart';

/// Shared layout of the sign-in screens: logo, title, subtitle, a centred
/// column at most 420 px wide, optional back button.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, this.subtitle, required this.children, this.onBack});

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: onBack == null
          ? null
          : AppBar(
              leading: IconButton(tooltip: context.l10n.back, icon: const Icon(Icons.arrow_back_rounded), onPressed: onBack),
            ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(NovaSpace.screen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (onBack == null) ...[
                    const Align(alignment: Alignment.centerLeft, child: NovaLogo(size: 40)),
                    const SizedBox(height: NovaSpace.x4),
                  ],
                  Semantics(header: true, child: Text(title, style: text.headlineLarge)),
                  if (subtitle != null) ...[
                    const SizedBox(height: NovaSpace.xs),
                    Text(subtitle!, style: text.bodyMedium!.copyWith(color: context.nova.textSecondary)),
                  ],
                  const SizedBox(height: NovaSpace.x3),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Question? Action" line under a form.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({super.key, required this.prompt, required this.action, required this.onPressed});

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.nova.textSecondary)),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}
