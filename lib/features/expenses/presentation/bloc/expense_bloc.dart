import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/expense_repository.dart';
import 'expense_event.dart';
import 'expense_state.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository _expenseRepository;
  StreamSubscription? _expenseStreamSubscription;

  ExpenseBloc({required ExpenseRepository expenseRepository})
      : _expenseRepository = expenseRepository,
        super(ExpenseInitial()) {
    on<ExpenseLoadRequested>(_onExpenseLoadRequested);
    on<ExpenseAddRequested>(_onExpenseAddRequested);
    on<ExpenseUpdateRequested>(_onExpenseUpdateRequested);
    on<ExpenseDeleteRequested>(_onExpenseDeleteRequested);
    on<ExpenseDeleteAllRequested>(_onExpenseDeleteAllRequested);
    on<ExpenseGetRequested>(_onExpenseGetRequested);
    on<ExpenseStreamRequested>(_onExpenseStreamRequested);
    on<ExpenseSearchRequested>(_onExpenseSearchRequested);
    on<ExpenseFilterRequested>(_onExpenseFilterRequested);
  }

  Future<void> _onExpenseLoadRequested(
    ExpenseLoadRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      final expenses = await _expenseRepository.getExpenses(
        category: event.category,
        startDate: event.startDate,
        endDate: event.endDate,
        searchQuery: event.searchQuery,
      );
      debugPrint('EXPANSE RESPONSE ${expenses}');
      emit(ExpenseLoaded(
        expenses: expenses,
        category: event.category,
        startDate: event.startDate,
        endDate: event.endDate,
        searchQuery: event.searchQuery,
      ));
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseAddRequested(
    ExpenseAddRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      await _expenseRepository.addExpense(event.expense);
      emit(const ExpenseOperationSuccess(message: 'Expense added successfully'));
      // Reload expenses
      add(const ExpenseLoadRequested());
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseUpdateRequested(
    ExpenseUpdateRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      await _expenseRepository.updateExpense(event.expense);
      emit(const ExpenseOperationSuccess(message: 'Expense updated successfully'));
      // Reload expenses
      add(const ExpenseLoadRequested());
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseDeleteRequested(
    ExpenseDeleteRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      await _expenseRepository.deleteExpense(event.expenseId);
      emit(const ExpenseOperationSuccess(message: 'Expense deleted successfully'));
      // Reload expenses
      add(const ExpenseLoadRequested());
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseDeleteAllRequested(
    ExpenseDeleteAllRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      await _expenseRepository.deleteAllExpenses();
      emit(const ExpenseOperationSuccess(message: 'All expenses deleted successfully'));
      // Reload expenses (should be empty now)
      add(const ExpenseLoadRequested());
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseGetRequested(
    ExpenseGetRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      final expense = await _expenseRepository.getExpense(event.expenseId);
      if (expense != null) {
        emit(ExpenseDetailLoaded(expense: expense));
      } else {
        emit(const ExpenseError(message: 'Expense not found'));
      }
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseStreamRequested(
    ExpenseStreamRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    await _expenseStreamSubscription?.cancel();
    
    try {
      _expenseStreamSubscription = _expenseRepository
          .getExpensesStream(
            category: event.category,
            startDate: event.startDate,
            endDate: event.endDate,
            limit: event.limit,
          )
          .listen(
            (expenses) => emit(ExpenseStreamLoaded(expenses: expenses)),
            onError: (error) => emit(ExpenseError(message: error.toString())),
          );
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseSearchRequested(
    ExpenseSearchRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      final expenses = await _expenseRepository.getExpenses(
        searchQuery: event.query,
        category: event.category,
      );
      emit(ExpenseLoaded(
        expenses: expenses,
        searchQuery: event.query,
        category: event.category,
      ));
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  Future<void> _onExpenseFilterRequested(
    ExpenseFilterRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());
    try {
      final expenses = await _expenseRepository.getExpenses(
        category: event.category,
        startDate: event.startDate,
        endDate: event.endDate,
      );
      emit(ExpenseLoaded(
        expenses: expenses,
        category: event.category,
        startDate: event.startDate,
        endDate: event.endDate,
      ));
    } catch (e) {
      emit(ExpenseError(message: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _expenseStreamSubscription?.cancel();
    return super.close();
  }
}
