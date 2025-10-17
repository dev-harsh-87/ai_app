import 'package:equatable/equatable.dart';

class CurrencyModel extends Equatable {
  final String code;
  final String symbol;
  final String name;
  final String locale;

  const CurrencyModel({
    required this.code,
    required this.symbol,
    required this.name,
    required this.locale,
  });

  @override
  List<Object> get props => [code, symbol, name, locale];

  factory CurrencyModel.fromJson(Map<String, dynamic> json) {
    return CurrencyModel(
      code: json['code'] as String,
      symbol: json['symbol'] as String,
      name: json['name'] as String,
      locale: json['locale'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'symbol': symbol,
      'name': name,
      'locale': locale,
    };
  }

  CurrencyModel copyWith({
    String? code,
    String? symbol,
    String? name,
    String? locale,
  }) {
    return CurrencyModel(
      code: code ?? this.code,
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      locale: locale ?? this.locale,
    );
  }
}

class SupportedCurrencies {
  static const List<CurrencyModel> currencies = [
    CurrencyModel(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
      locale: 'en_IN',
    ),
    CurrencyModel(
      code: 'USD',
      symbol: '\$',
      name: 'US Dollar',
      locale: 'en_US',
    ),
    CurrencyModel(
      code: 'EUR',
      symbol: '€',
      name: 'Euro',
      locale: 'en_EU',
    ),
    CurrencyModel(
      code: 'GBP',
      symbol: '£',
      name: 'British Pound',
      locale: 'en_GB',
    ),
    CurrencyModel(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese Yen',
      locale: 'ja_JP',
    ),
    CurrencyModel(
      code: 'CAD',
      symbol: 'C\$',
      name: 'Canadian Dollar',
      locale: 'en_CA',
    ),
    CurrencyModel(
      code: 'AUD',
      symbol: 'A\$',
      name: 'Australian Dollar',
      locale: 'en_AU',
    ),
    CurrencyModel(
      code: 'CHF',
      symbol: 'Fr',
      name: 'Swiss Franc',
      locale: 'de_CH',
    ),
    CurrencyModel(
      code: 'CNY',
      symbol: '¥',
      name: 'Chinese Yuan',
      locale: 'zh_CN',
    ),
    CurrencyModel(
      code: 'KRW',
      symbol: '₩',
      name: 'South Korean Won',
      locale: 'ko_KR',
    ),
    CurrencyModel(
      code: 'SGD',
      symbol: 'S\$',
      name: 'Singapore Dollar',
      locale: 'en_SG',
    ),
    CurrencyModel(
      code: 'HKD',
      symbol: 'HK\$',
      name: 'Hong Kong Dollar',
      locale: 'en_HK',
    ),
    CurrencyModel(
      code: 'BRL',
      symbol: 'R\$',
      name: 'Brazilian Real',
      locale: 'pt_BR',
    ),
    CurrencyModel(
      code: 'MXN',
      symbol: '\$',
      name: 'Mexican Peso',
      locale: 'es_MX',
    ),
    CurrencyModel(
      code: 'RUB',
      symbol: '₽',
      name: 'Russian Ruble',
      locale: 'ru_RU',
    ),
  ];

  static CurrencyModel get defaultCurrency => currencies.first; // INR

  static CurrencyModel? getCurrencyByCode(String code) {
    try {
      return currencies.firstWhere((currency) => currency.code == code);
    } catch (e) {
      return null;
    }
  }

  static List<String> get currencyCodes => currencies.map((c) => c.code).toList();
  static List<String> get currencyNames => currencies.map((c) => c.name).toList();
}
