import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _inrCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  static String currencyINR(num value) => _inrCurrency.format(value);

  static String dateShort(DateTime d) => DateFormat('MMM d, y').format(d);
  static String dateLong(DateTime d) => DateFormat('EEEE, MMM d, y • hh:mm a').format(d);
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);

  static String androidBannerId = 'ca-app-pub-3940256099942544/9214589741';
  static String iosBannerId = 'ca-app-pub-3940256099942544/2435281174';
}
