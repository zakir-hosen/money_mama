import 'package:intl/intl.dart';

final NumberFormat _moneyNumber = NumberFormat('#,##0.00', 'en_US');

/// Formats an amount with thousands separators and two decimals,
/// e.g. formatMoney(64000, '৳') -> '৳64,000.00'.
/// Negative amounts put the minus before the symbol: '-৳1,250.00'.
String formatMoney(double amount, String symbol) {
  final sign = amount < 0 ? '-' : '';
  return '$sign$symbol${_moneyNumber.format(amount.abs())}';
}

/// The largest amount a record or budget can have. Anything longer doesn't
/// fit the pages, and very large numbers lose accuracy.
const double maxAmount = 999999999.99;

const String amountTooLargeMessage = 'Enter 999,999,999.99 or less';

/// Reads a typed amount, accepting "1,250.50" as well as "1250.50", rounded
/// to the 2 decimal places that are stored. Returns null if it isn't a number.
double? parseAmount(String text) {
  final amount = double.tryParse(text.trim().replaceAll(',', ''));
  if (amount == null || !amount.isFinite) return null;
  return double.parse(amount.toStringAsFixed(2));
}
