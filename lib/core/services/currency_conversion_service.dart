import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/currency_model.dart';

class CurrencyConversionService {
  static const String _exchangeRatesKey = 'exchange_rates';
  static const String _lastUpdateKey = 'exchange_rates_last_update';
  static const String _baseCurrencyKey = 'base_currency';
  
  // Default exchange rates (relative to USD as base)
  // In a real app, you would fetch these from an API like exchangerate-api.com
  static const Map<String, double> _defaultExchangeRates = {
    'USD': 1.0,      // Base currency
    'INR': 83.12,    // 1 USD = 83.12 INR
    'EUR': 0.92,     // 1 USD = 0.92 EUR
    'GBP': 0.79,     // 1 USD = 0.79 GBP
    'JPY': 149.50,   // 1 USD = 149.50 JPY
    'CAD': 1.36,     // 1 USD = 1.36 CAD
    'AUD': 1.53,     // 1 USD = 1.53 AUD
    'CHF': 0.88,     // 1 USD = 0.88 CHF
    'CNY': 7.24,     // 1 USD = 7.24 CNY
    'KRW': 1337.50,  // 1 USD = 1337.50 KRW
    'SGD': 1.35,     // 1 USD = 1.35 SGD
    'HKD': 7.83,     // 1 USD = 7.83 HKD
    'BRL': 5.02,     // 1 USD = 5.02 BRL
    'MXN': 17.89,    // 1 USD = 17.89 MXN
    'RUB': 97.50,    // 1 USD = 97.50 RUB
  };

  static Map<String, double> _exchangeRates = Map.from(_defaultExchangeRates);
  static String _baseCurrency = 'USD';

  /// Initialize the currency conversion service
  static Future<void> initialize() async {
    await _loadExchangeRates();
    await _loadBaseCurrency();
  }

  /// Get the current base currency (currency in which amounts are stored)
  static String get baseCurrency => _baseCurrency;

  /// Set the base currency (currency in which amounts are stored)
  static Future<void> setBaseCurrency(String currencyCode) async {
    _baseCurrency = currencyCode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseCurrencyKey, currencyCode);
  }

  /// Convert amount from one currency to another
  static double convertCurrency(
    double amount,
    String fromCurrency,
    String toCurrency,
  ) {
    if (fromCurrency == toCurrency) return amount;

    final fromRate = _exchangeRates[fromCurrency];
    final toRate = _exchangeRates[toCurrency];

    if (fromRate == null || toRate == null) {
      debugPrint('⚠️ Exchange rate not found for $fromCurrency or $toCurrency');
      return amount; // Return original amount if rates not available
    }

    // Convert to USD first, then to target currency
    final usdAmount = amount / fromRate;
    final convertedAmount = usdAmount * toRate;

    debugPrint('💱 Converting $amount $fromCurrency = $convertedAmount $toCurrency');
    return convertedAmount;
  }

  /// Convert amount from base currency to display currency
  static double convertFromBase(double amount, String toCurrency) {
    return convertCurrency(amount, _baseCurrency, toCurrency);
  }

  /// Convert amount from display currency to base currency
  static double convertToBase(double amount, String fromCurrency) {
    return convertCurrency(amount, fromCurrency, _baseCurrency);
  }

  /// Get exchange rate between two currencies
  static double getExchangeRate(String fromCurrency, String toCurrency) {
    if (fromCurrency == toCurrency) return 1.0;

    final fromRate = _exchangeRates[fromCurrency];
    final toRate = _exchangeRates[toCurrency];

    if (fromRate == null || toRate == null) return 1.0;

    return toRate / fromRate;
  }

  /// Update exchange rates (in a real app, this would fetch from an API)
  static Future<void> updateExchangeRates([Map<String, double>? newRates]) async {
    if (newRates != null) {
      _exchangeRates = Map.from(newRates);
    } else {
      // In a real app, you would fetch from an API here
      // For now, we'll use the default rates
      _exchangeRates = Map.from(_defaultExchangeRates);
    }

    await _saveExchangeRates();
    debugPrint('💱 Exchange rates updated');
  }

  /// Get all available exchange rates
  static Map<String, double> get exchangeRates => Map.from(_exchangeRates);

  /// Check if exchange rates are stale (older than 24 hours)
  static Future<bool> areRatesStale() async {
    final prefs = await SharedPreferences.getInstance();
    final lastUpdate = prefs.getInt(_lastUpdateKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    const oneDay = 24 * 60 * 60 * 1000; // 24 hours in milliseconds
    
    return (now - lastUpdate) > oneDay;
  }

  /// Load exchange rates from SharedPreferences
  static Future<void> _loadExchangeRates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ratesJson = prefs.getString(_exchangeRatesKey);
      
      if (ratesJson != null) {
        final Map<String, dynamic> ratesMap = jsonDecode(ratesJson);
        _exchangeRates = ratesMap.map((key, value) => MapEntry(key, value.toDouble()));
        debugPrint('💱 Loaded exchange rates from storage');
      } else {
        _exchangeRates = Map.from(_defaultExchangeRates);
        await _saveExchangeRates();
        debugPrint('💱 Using default exchange rates');
      }
    } catch (e) {
      debugPrint('⚠️ Error loading exchange rates: $e');
      _exchangeRates = Map.from(_defaultExchangeRates);
    }
  }

  /// Save exchange rates to SharedPreferences
  static Future<void> _saveExchangeRates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ratesJson = jsonEncode(_exchangeRates);
      await prefs.setString(_exchangeRatesKey, ratesJson);
      await prefs.setInt(_lastUpdateKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('⚠️ Error saving exchange rates: $e');
    }
  }

  /// Load base currency from SharedPreferences
  static Future<void> _loadBaseCurrency() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _baseCurrency = prefs.getString(_baseCurrencyKey) ?? 'USD';
      debugPrint('💱 Base currency: $_baseCurrency');
    } catch (e) {
      debugPrint('⚠️ Error loading base currency: $e');
      _baseCurrency = 'USD';
    }
  }

  /// Format currency with conversion
  static String formatWithConversion(
    double amount,
    String fromCurrency,
    CurrencyModel toCurrency,
  ) {
    final convertedAmount = convertCurrency(amount, fromCurrency, toCurrency.code);
    return '${toCurrency.symbol}${convertedAmount.toStringAsFixed(2)}';
  }

  /// Get conversion info for display
  static String getConversionInfo(
    double amount,
    String fromCurrency,
    String toCurrency,
  ) {
    if (fromCurrency == toCurrency) return '';
    
    final rate = getExchangeRate(fromCurrency, toCurrency);
    return '1 $fromCurrency = ${rate.toStringAsFixed(4)} $toCurrency';
  }
}
