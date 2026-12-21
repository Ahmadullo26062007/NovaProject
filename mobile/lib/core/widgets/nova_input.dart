import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../theme/nova_colors.dart';
import '../theme/nova_typography.dart';

enum NovaInputKind { text, password, amount, phone, search, multiline }

/// Text field from the design system. `amount` groups thousands while typing ("150 000,50")
/// and [AmountInputFormatter.toApi] turns it into the API's decimal string ("150000.50").
class NovaInput extends StatefulWidget {
  const NovaInput({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.kind = NovaInputKind.text,
    this.errorText,
    this.validator,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.autofillHints,
    this.suffixText,
    this.keyboardType,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final NovaInputKind kind;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final String? suffixText;
  final TextInputType? keyboardType;

  @override
  State<NovaInput> createState() => _NovaInputState();
}

class _NovaInputState extends State<NovaInput> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final kind = widget.kind;

    final style = switch (kind) {
      NovaInputKind.amount => NovaTypography.amount(text.headlineMedium!),
      _ => text.bodyLarge,
    };

    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      textInputAction: widget.textInputAction ?? (kind == NovaInputKind.multiline ? TextInputAction.newline : TextInputAction.next),
      autofillHints: widget.autofillHints,
      obscureText: kind == NovaInputKind.password && _obscured,
      enableSuggestions: kind != NovaInputKind.password,
      autocorrect: kind == NovaInputKind.text || kind == NovaInputKind.multiline,
      minLines: kind == NovaInputKind.multiline ? 3 : 1,
      maxLines: kind == NovaInputKind.multiline ? 6 : 1,
      style: style,
      keyboardType:
          widget.keyboardType ??
          switch (kind) {
            NovaInputKind.amount => const TextInputType.numberWithOptions(decimal: true),
            NovaInputKind.phone => TextInputType.phone,
            NovaInputKind.multiline => TextInputType.multiline,
            _ => TextInputType.text,
          },
      inputFormatters: switch (kind) {
        NovaInputKind.amount => [AmountInputFormatter()],
        NovaInputKind.phone => [UzPhoneInputFormatter()],
        _ => null,
      },
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint ?? (kind == NovaInputKind.phone ? '+998 90 123 45 67' : null),
        errorText: widget.errorText,
        errorMaxLines: 3,
        suffixText: widget.suffixText,
        prefixIcon: kind == NovaInputKind.search ? Icon(Icons.search_rounded, color: c.textTertiary) : null,
        suffixIcon: kind == NovaInputKind.password
            ? IconButton(
                tooltip: _obscured ? context.l10n.showPassword : context.l10n.hidePassword,
                icon: Icon(_obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: c.textTertiary),
                onPressed: () => setState(() => _obscured = !_obscured),
              )
            : null,
      ),
    );
  }
}

/// Groups thousands with spaces, accepts "," or "." as the decimal separator (max 2 decimals).
class AmountInputFormatter extends TextInputFormatter {
  static const _space = '\u00A0';

  /// "150 000,5" → "150000.5" (decimal string for the API); null when empty.
  static String? toApi(String text) {
    final cleaned = text.replaceAll(_space, '').replaceAll(' ', '').replaceAll(',', '.');
    return cleaned.isEmpty ? null : cleaned;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.replaceAll(_space, '').replaceAll(' ', '').replaceAll('.', ',');
    if (raw.isEmpty) return newValue.copyWith(text: '', selection: const TextSelection.collapsed(offset: 0));
    if (!RegExp(r'^\d{0,16}(,\d{0,2})?$').hasMatch(raw)) return oldValue;

    final parts = raw.split(',');
    var integer = parts[0].replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < integer.length; i++) {
      if (i > 0 && (integer.length - i) % 3 == 0) buffer.write(_space);
      buffer.write(integer[i]);
    }
    integer = buffer.toString();
    final text = parts.length > 1 ? '$integer,${parts[1]}' : integer;

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// "+998 90 123 45 67" mask for Uzbek numbers; other "+" numbers are left as typed.
class UzPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return newValue.copyWith(text: '', selection: const TextSelection.collapsed(offset: 0));
    if (!digits.startsWith('998')) {
      if (digits.length <= 9 && !newValue.text.startsWith('+')) digits = '998$digits';
    }
    if (!digits.startsWith('998')) {
      final text = '+$digits';
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    digits = digits.substring(0, digits.length.clamp(0, 12));

    final groups = [3, 2, 3, 2, 2];
    final out = StringBuffer('+');
    var index = 0;
    for (final size in groups) {
      if (index >= digits.length) break;
      if (index > 0) out.write(' ');
      final end = (index + size).clamp(0, digits.length);
      out.write(digits.substring(index, end));
      index = end;
    }
    final text = out.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
