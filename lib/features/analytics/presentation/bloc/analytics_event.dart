import 'package:equatable/equatable.dart';

abstract class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class AnalyticsDailyRequested extends AnalyticsEvent {
  final DateTime date;

  const AnalyticsDailyRequested({required this.date});

  @override
  List<Object> get props => [date];
}

class AnalyticsWeeklyRequested extends AnalyticsEvent {
  final DateTime startOfWeek;

  const AnalyticsWeeklyRequested({required this.startOfWeek});

  @override
  List<Object> get props => [startOfWeek];
}

class AnalyticsMonthlyRequested extends AnalyticsEvent {
  final int year;
  final int month;

  const AnalyticsMonthlyRequested({
    required this.year,
    required this.month,
  });

  @override
  List<Object> get props => [year, month];
}

class AnalyticsYearlyRequested extends AnalyticsEvent {
  final int year;

  const AnalyticsYearlyRequested({required this.year});

  @override
  List<Object> get props => [year];
}

class AnalyticsCategoryRequested extends AnalyticsEvent {
  final DateTime? startDate;
  final DateTime? endDate;

  const AnalyticsCategoryRequested({
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [startDate, endDate];
}

class AnalyticsTrendsRequested extends AnalyticsEvent {
  final DateTime startDate;
  final DateTime endDate;
  final String period;

  const AnalyticsTrendsRequested({
    required this.startDate,
    required this.endDate,
    required this.period,
  });

  @override
  List<Object> get props => [startDate, endDate, period];
}
