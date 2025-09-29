import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/analytics_repository.dart';
import 'analytics_event.dart';
import 'analytics_state.dart';

class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final AnalyticsRepository _analyticsRepository;

  AnalyticsBloc({required AnalyticsRepository analyticsRepository})
      : _analyticsRepository = analyticsRepository,
        super(AnalyticsInitial()) {
    on<AnalyticsDailyRequested>(_onAnalyticsDailyRequested);
    on<AnalyticsWeeklyRequested>(_onAnalyticsWeeklyRequested);
    on<AnalyticsMonthlyRequested>(_onAnalyticsMonthlyRequested);
    on<AnalyticsYearlyRequested>(_onAnalyticsYearlyRequested);
    on<AnalyticsCategoryRequested>(_onAnalyticsCategoryRequested);
    on<AnalyticsTrendsRequested>(_onAnalyticsTrendsRequested);
  }

  Future<void> _onAnalyticsDailyRequested(
    AnalyticsDailyRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      final data = await _analyticsRepository.getDailyExpenses(event.date);
      emit(AnalyticsDailyLoaded(data: data, date: event.date));
    } catch (e) {
      emit(AnalyticsError(message: e.toString()));
    }
  }

  Future<void> _onAnalyticsWeeklyRequested(
    AnalyticsWeeklyRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      final data = await _analyticsRepository.getWeeklyExpenses(event.startOfWeek);
      emit(AnalyticsWeeklyLoaded(data: data, startOfWeek: event.startOfWeek));
    } catch (e) {
      emit(AnalyticsError(message: e.toString()));
    }
  }

  Future<void> _onAnalyticsMonthlyRequested(
    AnalyticsMonthlyRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      final data = await _analyticsRepository.getMonthlyExpenses(event.year, event.month);
      emit(AnalyticsMonthlyLoaded(data: data, year: event.year, month: event.month));
    } catch (e) {
      emit(AnalyticsError(message: e.toString()));
    }
  }

  Future<void> _onAnalyticsYearlyRequested(
    AnalyticsYearlyRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      final data = await _analyticsRepository.getYearlyExpenses(event.year);
      emit(AnalyticsYearlyLoaded(data: data, year: event.year));
    } catch (e) {
      emit(AnalyticsError(message: e.toString()));
    }
  }

  Future<void> _onAnalyticsCategoryRequested(
    AnalyticsCategoryRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      final data = await _analyticsRepository.getCategoryExpenses(
        startDate: event.startDate,
        endDate: event.endDate,
      );
      emit(AnalyticsCategoryLoaded(
        data: data,
        startDate: event.startDate,
        endDate: event.endDate,
      ));
    } catch (e) {
      emit(AnalyticsError(message: e.toString()));
    }
  }

  Future<void> _onAnalyticsTrendsRequested(
    AnalyticsTrendsRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      final data = await _analyticsRepository.getExpenseTrends(
        startDate: event.startDate,
        endDate: event.endDate,
        period: event.period,
      );
      emit(AnalyticsTrendsLoaded(
        data: data,
        startDate: event.startDate,
        endDate: event.endDate,
        period: event.period,
      ));
    } catch (e) {
      emit(AnalyticsError(message: e.toString()));
    }
  }
}
