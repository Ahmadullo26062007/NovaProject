import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../data/money_models.dart';

export '../../../core/widgets/nova_sheets.dart';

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

/// Validator for NovaInput(kind: amount): > 0, at most two decimals.
String? amountValidator(AppLocalizations l10n, String? text) {
  final value = text?.replaceAll('\u00A0', '').replaceAll(' ', '').replaceAll(',', '.');
  if (value == null || value.isEmpty) return l10n.fieldRequired;
  if (!RegExp(r'^\d{1,16}(\.\d{1,2})?$').hasMatch(value) || RegExp(r'^0+(\.0+)?$').hasMatch(value)) return l10n.amountInvalid;
  return null;
}
