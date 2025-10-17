import 'package:equatable/equatable.dart';
import '../../../../core/models/currency_model.dart';

abstract class CurrencyState extends Equatable {
  const CurrencyState();

  @override
  List<Object?> get props => [];
}

class CurrencyInitial extends CurrencyState {}

class CurrencyLoading extends CurrencyState {}

class CurrencyLoaded extends CurrencyState {
  final CurrencyModel selectedCurrency;
  final List<CurrencyModel> availableCurrencies;

  const CurrencyLoaded({
    required this.selectedCurrency,
    required this.availableCurrencies,
  });

  @override
  List<Object> get props => [selectedCurrency, availableCurrencies];

  CurrencyLoaded copyWith({
    CurrencyModel? selectedCurrency,
    List<CurrencyModel>? availableCurrencies,
  }) {
    return CurrencyLoaded(
      selectedCurrency: selectedCurrency ?? this.selectedCurrency,
      availableCurrencies: availableCurrencies ?? this.availableCurrencies,
    );
  }
}

class CurrencyError extends CurrencyState {
  final String message;

  const CurrencyError({required this.message});

  @override
  List<Object> get props => [message];
}
