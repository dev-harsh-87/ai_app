import 'package:equatable/equatable.dart';
import '../../../../core/models/currency_model.dart';

abstract class CurrencyEvent extends Equatable {
  const CurrencyEvent();

  @override
  List<Object?> get props => [];
}

class CurrencyLoadRequested extends CurrencyEvent {}

class CurrencyChangeRequested extends CurrencyEvent {
  final CurrencyModel currency;

  const CurrencyChangeRequested({required this.currency});

  @override
  List<Object> get props => [currency];
}
