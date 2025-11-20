import 'package:intl/intl.dart';
import '../models/currency_model.dart';

class AppFormatters {
  static final NumberFormat _inrCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  
  // Legacy method for backward compatibility
  static String currencyINR(num value) => _inrCurrency.format(value);
  
  // New dynamic currency formatting method
  static String currency(num value, CurrencyModel currencyModel) {
    final formatter = NumberFormat.currency(
      locale: currencyModel.locale,
      symbol: currencyModel.symbol,
    );
    return formatter.format(value);
  }
  
  // Simplified currency formatting with just symbol
  static String currencySimple(num value, String symbol) {
    return '$symbol${value.toStringAsFixed(2)}';
  }

  static String dateShort(DateTime d) => DateFormat('MMM d, y').format(d);
  static String dateLong(DateTime d) => DateFormat('EEEE, MMM d, y • hh:mm a').format(d);
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);

  // Live ID
  static String androidBannerId = 'ca-app-pub-4225354302107412/9302244752';
  static String iosBannerId = 'ca-app-pub-4225354302107412/7654121166';

  // Test ID
  //static String androidBannerId = 'ca-app-pub-3940256099942544/9214589741';
  // static String iosBannerId = 'ca-app-pub-3940256099942544/2435281174';
}
