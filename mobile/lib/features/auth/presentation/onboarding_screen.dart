import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_logo.dart';

/// First launch only: three short pages + language choice.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  static const _languages = {'uz': 'O‘zbekcha', 'ru': 'Русский', 'en': 'English'};

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish(String route) async {
    await ref.read(preferencesProvider).setOnboarded();
    if (mounted) context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final locale = ref.watch(localeControllerProvider);
    final slides = [
      (Icons.account_balance_wallet_rounded, l10n.onboardingMoneyTitle, l10n.onboardingMoneyBody),
      (Icons.event_note_rounded, l10n.onboardingPlanTitle, l10n.onboardingPlanBody),
      (Icons.auto_awesome_rounded, l10n.onboardingGoalsTitle, l10n.onboardingGoalsBody),
    ];
    final last = _index == slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(NovaSpace.screen),
              child: Column(
                children: [
                  Row(
                    children: [
                      const NovaLogo(size: 32),
                      const Spacer(),
                      PopupMenuButton<String>(
                        tooltip: l10n.languageLabel,
                        position: PopupMenuPosition.under,
                        offset: const Offset(0, NovaSpace.xs),
                        constraints: const BoxConstraints(minWidth: 180),
                        onSelected: (code) => ref.read(localeControllerProvider.notifier).set(Locale(code)),
                        itemBuilder: (_) => [
                          for (final e in _languages.entries)
                            PopupMenuItem(
                              value: e.key,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      e.value,
                                      style: e.key == locale.languageCode
                                          ? text.bodyLarge!.copyWith(color: NovaBrand.indigo, fontWeight: FontWeight.w600)
                                          : null,
                                    ),
                                  ),
                                  if (e.key == locale.languageCode) const Icon(Icons.check_rounded, color: NovaBrand.indigo, size: 20),
                                ],
                              ),
                            ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.all(NovaSpace.s),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.language_rounded, size: 20),
                              const SizedBox(width: NovaSpace.xs),
                              Text(_languages[locale.languageCode] ?? '', style: text.labelLarge),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      onPageChanged: (i) => setState(() => _index = i),
                      children: [
                        for (final (icon, title, body) in slides)
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 128,
                                height: 128,
                                decoration: const BoxDecoration(gradient: NovaBrand.aurora, shape: BoxShape.circle),
                                child: Icon(icon, size: 56, color: Colors.white),
                              ),
                              const SizedBox(height: NovaSpace.x3),
                              Text(title, style: text.headlineLarge, textAlign: TextAlign.center),
                              const SizedBox(height: NovaSpace.m),
                              Text(
                                body,
                                style: text.bodyLarge!.copyWith(color: context.nova.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < slides.length; i++)
                        AnimatedContainer(
                          duration: NovaMotion.fast,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? NovaBrand.indigo : context.nova.border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: NovaSpace.x3),
                  if (last)
                    NovaButton(
                      label: l10n.onboardingStart,
                      variant: NovaButtonVariant.aurora,
                      size: NovaButtonSize.lg,
                      expand: true,
                      onPressed: () => _finish(Routes.register),
                    )
                  else
                    NovaButton(
                      label: l10n.next,
                      size: NovaButtonSize.lg,
                      expand: true,
                      onPressed: () => _pages.nextPage(duration: NovaMotion.base, curve: NovaMotion.baseCurve),
                    ),
                  const SizedBox(height: NovaSpace.s),
                  TextButton(onPressed: () => _finish(Routes.login), child: Text(l10n.onboardingHaveAccount)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
