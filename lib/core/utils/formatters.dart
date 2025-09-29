import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _inrCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  static String currencyINR(num value) => _inrCurrency.format(value);

  static String dateShort(DateTime d) => DateFormat('MMM d, y').format(d);
  static String dateLong(DateTime d) => DateFormat('EEEE, MMM d, y • hh:mm a').format(d);
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);
}
