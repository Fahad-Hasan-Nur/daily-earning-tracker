import 'package:intl/intl.dart';

final _withDecimals = NumberFormat('#,##0.00', 'en_US');
final _whole = NumberFormat('#,##0', 'en_US');

/// Splits an amount into its sign and its grouped digits, such as `-` and
/// `12,450.00`.
///
/// Negative amounts always get `-`; positive ones get `+` only when [plus]
/// is set. Amounts that round to zero get no sign at all, so a tiny negative
/// never shows up as `-0.00`.
({String sign, String digits}) amountParts(
  double value, {
  bool decimals = true,
  bool plus = false,
}) {
  final digits = (decimals ? _withDecimals : _whole).format(value.abs());
  final isZero = !digits.contains(RegExp('[1-9]'));
  final sign = isZero
      ? ''
      : value < 0
      ? '-'
      : plus
      ? '+'
      : '';
  return (sign: sign, digits: digits);
}

/// Formats an amount of Bangladeshi taka, such as `৳ 12,450.00`. The sign,
/// when there is one, goes before the taka symbol: `-৳ 120.00`.
String taka(double value, {bool decimals = true, bool plus = false}) {
  final parts = amountParts(value, decimals: decimals, plus: plus);
  return '${parts.sign}৳ ${parts.digits}';
}

/// Formats an amount without the taka symbol, for tight columns of figures
/// where the currency is already clear.
String plainAmount(double value, {bool decimals = false}) {
  final parts = amountParts(value, decimals: decimals);
  return '${parts.sign}${parts.digits}';
}
