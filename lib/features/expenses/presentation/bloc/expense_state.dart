import 'package:equatable/equatable.dart';
import '../../data/models/expense_model.dart';

abstract class ExpenseState extends Equatable {
  const ExpenseState();

  @override
  List<Object?> get props => [];
}

class ExpenseInitial extends ExpenseState {}

class ExpenseLoading extends ExpenseState {}

class ExpenseLoaded extends ExpenseState {
  final List<ExpenseModel> expenses;
  final String? category;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? searchQuery;

  const ExpenseLoaded({
    required this.expenses,
    this.category,
    this.startDate,
    this.endDate,
    this.searchQuery,
  });

  @override
  List<Object?> get props => [expenses, category, startDate, endDate, searchQuery];
}

class ExpenseStreamLoaded extends ExpenseState {
  final List<ExpenseModel> expenses;

  const ExpenseStreamLoaded({required this.expenses});

  @override
  List<Object> get props => [expenses];
}

class ExpenseOperationSuccess extends ExpenseState {
  final String message;

  const ExpenseOperationSuccess({required this.message});

  @override
  List<Object> get props => [message];
}

class ExpenseError extends ExpenseState {
  final String message;

  const ExpenseError({required this.message});

  @override
  List<Object> get props => [message];
}

class ExpenseDetailLoaded extends ExpenseState {
  final ExpenseModel expense;

  const ExpenseDetailLoaded({required this.expense});

  @override
  List<Object> get props => [expense];
}
