import 'package:equatable/equatable.dart';

abstract class AnalyticsState extends Equatable {
  const AnalyticsState();

  @override
  List<Object?> get props => [];
}

class AnalyticsInitial extends AnalyticsState {}

class AnalyticsLoading extends AnalyticsState {}

class AnalyticsDailyLoaded extends AnalyticsState {
  final Map<String, double> data;
  final DateTime date;

  const AnalyticsDailyLoaded({
    required this.data,
    required this.date,
  });

  @override
  List<Object> get props => [data, date];
}

class AnalyticsWeeklyLoaded extends AnalyticsState {
  final Map<String, double> data;
  final DateTime startOfWeek;

  const AnalyticsWeeklyLoaded({
    required this.data,
    required this.startOfWeek,
  });

  @override
  List<Object> get props => [data, startOfWeek];
}

class AnalyticsMonthlyLoaded extends AnalyticsState {
  final Map<String, double> data;
  final int year;
  final int month;

  const AnalyticsMonthlyLoaded({
    required this.data,
    required this.year,
    required this.month,
  });

  @override
  List<Object> get props => [data, year, month];
}

class AnalyticsYearlyLoaded extends AnalyticsState {
  final Map<String, double> data;
  final int year;

  const AnalyticsYearlyLoaded({
    required this.data,
    required this.year,
  });

  @override
  List<Object> get props => [data, year];
}

class AnalyticsCategoryLoaded extends AnalyticsState {
  final Map<String, double> data;
  final DateTime? startDate;
  final DateTime? endDate;

  const AnalyticsCategoryLoaded({
    required this.data,
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [data, startDate, endDate];
}

class AnalyticsTrendsLoaded extends AnalyticsState {
  final List<Map<String, dynamic>> data;
  final DateTime startDate;
  final DateTime endDate;
  final String period;

  const AnalyticsTrendsLoaded({
    required this.data,
    required this.startDate,
    required this.endDate,
    required this.period,
  });

  @override
  List<Object> get props => [data, startDate, endDate, period];
}

class AnalyticsError extends AnalyticsState {
  final String message;

  const AnalyticsError({required this.message});

  @override
  List<Object> get props => [message];
}
