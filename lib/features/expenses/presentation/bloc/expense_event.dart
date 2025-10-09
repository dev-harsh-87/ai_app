import 'package:equatable/equatable.dart';
import '../../data/models/expense_model.dart';

abstract class ExpenseEvent extends Equatable {
  const ExpenseEvent();

  @override
  List<Object?> get props => [];
}

class ExpenseLoadRequested extends ExpenseEvent {
  final String? category;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? searchQuery;

  const ExpenseLoadRequested({
    this.category,
    this.startDate,
    this.endDate,
    this.searchQuery,
  });

  @override
  List<Object?> get props => [category, startDate, endDate, searchQuery];
}

class ExpenseAddRequested extends ExpenseEvent {
  final ExpenseModel expense;

  const ExpenseAddRequested({required this.expense});

  @override
  List<Object> get props => [expense];
}

class ExpenseUpdateRequested extends ExpenseEvent {
  final ExpenseModel expense;

  const ExpenseUpdateRequested({required this.expense});

  @override
  List<Object> get props => [expense];
}

class ExpenseDeleteRequested extends ExpenseEvent {
  final String expenseId;

  const ExpenseDeleteRequested({required this.expenseId});

  @override
  List<Object> get props => [expenseId];
}

class ExpenseDeleteAllRequested extends ExpenseEvent {
  const ExpenseDeleteAllRequested();

  @override
  List<Object> get props => [];
}

class ExpenseGetRequested extends ExpenseEvent {
  final String expenseId;

  const ExpenseGetRequested({required this.expenseId});

  @override
  List<Object> get props => [expenseId];
}

class ExpenseStreamRequested extends ExpenseEvent {
  final String? category;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? limit;

  const ExpenseStreamRequested({
    this.category,
    this.startDate,
    this.endDate,
    this.limit,
  });

  @override
  List<Object?> get props => [category, startDate, endDate, limit];
}

class ExpenseSearchRequested extends ExpenseEvent {
  final String query;
  final String? category;

  const ExpenseSearchRequested({
    required this.query,
    this.category,
  });

  @override
  List<Object?> get props => [query, category];
}

class ExpenseFilterRequested extends ExpenseEvent {
  final String? category;
  final DateTime? startDate;
  final DateTime? endDate;

  const ExpenseFilterRequested({
    this.category,
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [category, startDate, endDate];
}
