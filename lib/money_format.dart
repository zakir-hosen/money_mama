import 'package:intl/intl.dart';

final NumberFormat _moneyNumber = NumberFormat('#,##0.00', 'en_US');

/// Formats an amount with thousands separators and two decimals,
/// e.g. formatMoney(64000, '৳') -> '৳64,000.00'.
/// Negative amounts put the minus before the symbol: '-৳1,250.00'.
String formatMoney(double amount, String symbol) {
  final sign = amount < 0 ? '-' : '';
  return '$sign$symbol${_moneyNumber.format(amount.abs())}';
}
