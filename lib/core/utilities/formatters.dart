import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// Formats dates and money according to the user's settings.
class AppFormatters {
  const AppFormatters({required this.datePattern, required this.currencyCode});

  final String datePattern;
  final String currencyCode;

  String date(DateTime? date) => date == null ? '—' : DateFormat(datePattern).format(date);

  String dateTime(DateTime date) => '${DateFormat(datePattern).format(date)} · ${DateFormat.jm().format(date)}';

  String monthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

  String money(num amount) {
    final currency = AppConstants.currencies.firstWhere(
      (c) => c.code == currencyCode,
      orElse: () => AppConstants.currencies.first,
    );
    return NumberFormat.currency(symbol: currency.symbol, decimalDigits: currency.decimals).format(amount);
  }
}
