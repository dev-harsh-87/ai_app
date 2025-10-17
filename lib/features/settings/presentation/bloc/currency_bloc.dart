import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/models/currency_model.dart';
import 'currency_event.dart';
import 'currency_state.dart';

class CurrencyBloc extends Bloc<CurrencyEvent, CurrencyState> {
  final SettingsService _settingsService;

  CurrencyBloc({required SettingsService settingsService})
      : _settingsService = settingsService,
        super(CurrencyInitial()) {
    on<CurrencyLoadRequested>(_onCurrencyLoadRequested);
    on<CurrencyChangeRequested>(_onCurrencyChangeRequested);
  }

  Future<void> _onCurrencyLoadRequested(
    CurrencyLoadRequested event,
    Emitter<CurrencyState> emit,
  ) async {
    emit(CurrencyLoading());
    try {
      final selectedCurrency = _settingsService.selectedCurrency;
      final availableCurrencies = SupportedCurrencies.currencies;
      
      emit(CurrencyLoaded(
        selectedCurrency: selectedCurrency,
        availableCurrencies: availableCurrencies,
      ));
    } catch (e) {
      emit(CurrencyError(message: 'Failed to load currency settings: $e'));
    }
  }

  Future<void> _onCurrencyChangeRequested(
    CurrencyChangeRequested event,
    Emitter<CurrencyState> emit,
  ) async {
    if (state is CurrencyLoaded) {
      final currentState = state as CurrencyLoaded;
      emit(CurrencyLoading());
      
      try {
        await _settingsService.setSelectedCurrency(event.currency);
        
        emit(currentState.copyWith(
          selectedCurrency: event.currency,
        ));
      } catch (e) {
        emit(CurrencyError(message: 'Failed to update currency: $e'));
        // Restore previous state on error
        emit(currentState);
      }
    }
  }
}
