/// Money is always an int in minor units (tiyin / cents), same as the API.
/// 45 000 so'm = 4500000. Doubles are only used for display.
library;

const _nbsp = ' ';

/// 4500000 UZS → "45 000", 1250 USD → "12.50".
String formatAmount(int minor, String currency) {
  final negative = minor < 0;
  final abs = minor.abs();
  final whole = abs ~/ 100;
  final cents = abs % 100;

  final grouped = _group(whole);
  final showCents = currency == 'USD' || cents != 0;
  final text = showCents ? '$grouped.${cents.toString().padLeft(2, '0')}' : grouped;
  return negative ? '−$text' : text;
}

/// "45 000 UZS" or "$12.50"
String formatMoney(int minor, String currency) {
  if (currency == 'USD') return '\$${formatAmount(minor, currency)}';
  return '${formatAmount(minor, currency)}$_nbsp$currency';
}

/// Short form for charts: 1180000 UZS-minor → "11 800" (thousands of so'm).
String formatThousands(int minor) => _group((minor / 100 / 1000).round());

String _group(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(_nbsp);
    buf.write(s[i]);
  }
  return buf.toString();
}

/// Reads what the user typed in the amount field: "45 000", "45000", "12.5", "12,50".
/// Returns null when it isn't a positive amount.
int? parseAmount(String input) {
  var s = input.replaceAll(RegExp(r'[\s ]'), '');
  if (s.isEmpty) return null;
  // a comma followed by 1–2 digits at the end is a decimal comma, otherwise a thousands separator
  if (RegExp(r',\d{1,2}$').hasMatch(s) && !s.contains('.')) {
    s = s.replaceAll(',', '.');
  } else {
    s = s.replaceAll(',', '');
  }
  final value = double.tryParse(s);
  if (value == null || value <= 0 || value > 1e12) return null;
  return (value * 100).round();
}

/// The text to put back into the amount field when editing an expense.
String amountInputText(int minor, String currency) {
  final cents = minor % 100;
  final whole = _group(minor ~/ 100);
  return cents == 0 ? whole : '$whole.${cents.toString().padLeft(2, '0')}';
}
