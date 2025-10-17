import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/currency_model.dart';
import '../../features/settings/presentation/bloc/currency_bloc.dart';
import '../../features/settings/presentation/bloc/currency_state.dart';
import '../utils/formatters.dart';
import 'currency_conversion_service.dart';

class CurrencyService {
  /// Convert amount from display currency to base currency for storage
  static double convertToBase(BuildContext context, double amount) {
    final currency = getCurrentCurrency(context);
    return CurrencyConversionService.convertToBase(amount, currency.code);
  }
  
  /// Convert amount from base currency to display currency
  static double convertFromBase(BuildContext context, double amount) {
    final currency = getCurrentCurrency(context);
    return CurrencyConversionService.convertFromBase(amount, currency.code);
  }
  
  /// Get conversion rate info for display
  static String getConversionInfo(BuildContext context, {String? fromCurrency}) {
    final currency = getCurrentCurrency(context);
    final baseCurrency = fromCurrency ?? CurrencyConversionService.baseCurrency;
    return CurrencyConversionService.getConversionInfo(1.0, baseCurrency, currency.code);
  }
  static CurrencyModel getCurrentCurrency(BuildContext context) {
    final currencyState = context.read<CurrencyBloc>().state;
    if (currencyState is CurrencyLoaded) {
      return currencyState.selectedCurrency;
    }
    return SupportedCurrencies.defaultCurrency;
  }

  static String formatCurrency(BuildContext context, num value, {String? fromCurrency}) {
    final currency = getCurrentCurrency(context);
    final baseCurrency = fromCurrency ?? CurrencyConversionService.baseCurrency;
    
    // Convert from base currency to display currency
    final convertedValue = CurrencyConversionService.convertCurrency(
      value.toDouble(),
      baseCurrency,
      currency.code,
    );
    
    return AppFormatters.currency(convertedValue, currency);
  }

  static String formatCurrencySimple(BuildContext context, num value, {String? fromCurrency}) {
    final currency = getCurrentCurrency(context);
    final baseCurrency = fromCurrency ?? CurrencyConversionService.baseCurrency;
    
    // Convert from base currency to display currency
    final convertedValue = CurrencyConversionService.convertCurrency(
      value.toDouble(),
      baseCurrency,
      currency.code,
    );
    
    return AppFormatters.currencySimple(convertedValue, currency.symbol);
  }

  static Widget buildCurrencyText(
    BuildContext context,
    num value, {
    TextStyle? style,
    bool useSimpleFormat = false,
    String? fromCurrency,
  }) {
    return BlocBuilder<CurrencyBloc, CurrencyState>(
      builder: (context, state) {
        if (state is CurrencyLoaded) {
          final baseCurrency = fromCurrency ?? CurrencyConversionService.baseCurrency;
          
          // Convert from base currency to display currency
          final convertedValue = CurrencyConversionService.convertCurrency(
            value.toDouble(),
            baseCurrency,
            state.selectedCurrency.code,
          );
          
          final formattedValue = useSimpleFormat
              ? AppFormatters.currencySimple(convertedValue, state.selectedCurrency.symbol)
              : AppFormatters.currency(convertedValue, state.selectedCurrency);
          
          return Text(
            formattedValue,
            style: style,
          );
        }
        
        // Fallback to INR if currency not loaded
        return Text(
          AppFormatters.currencyINR(value),
          style: style,
        );
      },
    );
  }
}
