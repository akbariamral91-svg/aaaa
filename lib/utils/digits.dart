import 'package:flutter/services.dart';

/// Converts Persian (۰-۹) and Arabic-Indic (٠-٩) digits to English digits.
String normalizeDigits(String input) {
  final sb = StringBuffer();
  for (final unit in input.runes) {
    if (unit >= 0x06F0 && unit <= 0x06F9) {
      sb.writeCharCode(0x30 + (unit - 0x06F0));
    } else if (unit >= 0x0660 && unit <= 0x0669) {
      sb.writeCharCode(0x30 + (unit - 0x0660));
    } else {
      sb.writeCharCode(unit);
    }
  }
  return sb.toString();
}

/// Converts English digits to Persian digits for display.
String toPersianDigits(String input) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final sb = StringBuffer();
  for (final ch in input.split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 0x30 && code <= 0x39) {
      sb.write(persian[code - 0x30]);
    } else {
      sb.write(ch);
    }
  }
  return sb.toString();
}

/// Input formatter: normalizes digits, drops non-digits, enforces max length.
class DigitsInputFormatter extends TextInputFormatter {
  final int maxLength;
  DigitsInputFormatter(this.maxLength);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = normalizeDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (text.length > maxLength) text = text.substring(0, maxLength);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
