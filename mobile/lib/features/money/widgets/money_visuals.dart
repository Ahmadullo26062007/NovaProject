import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../data/money_models.dart';

/// Backend icon keys (DefaultCategories) → Material icons.
IconData categoryIcon(String? key) => switch (key) {
  'basket' => Icons.shopping_basket_outlined,
  'coffee' => Icons.local_cafe_outlined,
  'car' => Icons.directions_car_outlined,
  'home' => Icons.home_outlined,
  'bolt' => Icons.bolt_outlined,
  'wifi' => Icons.wifi_rounded,
  'heart' => Icons.favorite_outline_rounded,
  'book' => Icons.menu_book_outlined,
  'shirt' => Icons.checkroom_outlined,
  'sparkles' => Icons.auto_awesome_outlined,
  'gift' => Icons.card_giftcard_outlined,
  'briefcase' => Icons.work_outline_rounded,
  'store' => Icons.storefront_outlined,
  'laptop' => Icons.laptop_mac_outlined,
  _ => Icons.label_outline_rounded,
};

Color parseHex(String? hex, Color fallback) {
  if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) return fallback;
  return Color(int.parse('FF${hex.substring(1)}', radix: 16));
}

/// Round tinted icon used in lists.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, this.category, this.type = TxType.expense, this.size = 40});

  final Category? category;
  final TxType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = type == TxType.transfer ? NovaBrand.indigo : parseHex(category?.color, context.nova.textTertiary);
    final icon = type == TxType.transfer ? Icons.swap_horiz_rounded : categoryIcon(category?.icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

String walletTypeLabel(AppLocalizations l10n, WalletType t) => switch (t) {
  WalletType.cash => l10n.walletTypeCash,
  WalletType.card => l10n.walletTypeCard,
  WalletType.bank => l10n.walletTypeBank,
  WalletType.savings => l10n.walletTypeSavings,
  WalletType.other => l10n.walletTypeOther,
};

IconData walletTypeIcon(WalletType t) => switch (t) {
  WalletType.cash => Icons.payments_outlined,
  WalletType.card => Icons.credit_card_rounded,
  WalletType.bank => Icons.account_balance_outlined,
  WalletType.savings => Icons.savings_outlined,
  WalletType.other => Icons.account_balance_wallet_outlined,
};

String txTypeLabel(AppLocalizations l10n, TxType t) => switch (t) {
  TxType.expense => l10n.typeExpense,
  TxType.income => l10n.typeIncome,
  TxType.transfer => l10n.typeTransfer,
};

Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String? confirmLabel}) async {
  final l10n = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.nova.error),
          onPressed: () => Navigator.of(c).pop(true),
          child: Text(confirmLabel ?? l10n.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showSnack(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Bottom-sheet frame for forms: title, scrollable body, keyboard-aware.
Future<T?> showFormSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: builder(c),
  ),
);

class FormSheetBody extends StatelessWidget {
  const FormSheetBody({super.key, required this.title, required this.children, this.actions = const []});

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(NovaSpace.screen, 0, NovaSpace.screen, NovaSpace.screen),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
              ...actions,
            ],
          ),
          const SizedBox(height: NovaSpace.l),
          ...children,
        ],
      ),
    );
  }
}

/// Validator for NovaInput(kind: amount): > 0, at most two decimals.
String? amountValidator(AppLocalizations l10n, String? text) {
  final value = text?.replaceAll('\u00A0', '').replaceAll(' ', '').replaceAll(',', '.');
  if (value == null || value.isEmpty) return l10n.fieldRequired;
  if (!RegExp(r'^\d{1,16}(\.\d{1,2})?$').hasMatch(value) || RegExp(r'^0+(\.0+)?$').hasMatch(value)) return l10n.amountInvalid;
  return null;
}
