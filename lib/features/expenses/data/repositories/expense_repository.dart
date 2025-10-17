import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;

  Future<String> addExpense(ExpenseModel expense) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final docRef = await _firestore.collection('expenses').add(
            expense.copyWith(userId: _currentUserId!).toFirestore(),
          );
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add transaction: $e');
    }
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      await _firestore
          .collection('expenses')
          .doc(expense.id)
          .update(expense.copyWith(
            userId: _currentUserId!,
            updatedAt: DateTime.now(),
          ).toFirestore());
    } catch (e) {
      throw Exception('Failed to update transaction: $e');
    }
  }

  Future<void> deleteExpense(String expenseId) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      await _firestore.collection('expenses').doc(expenseId).delete();
    } catch (e) {
      throw Exception('Failed to delete transaction: $e');
    }
  }

  Future<void> deleteAllExpenses() async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      // Get all expenses for the current user
      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      // Delete all expenses in batches (Firestore batch limit is 500)
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete all transactions: $e');
    }
  }

  Future<ExpenseModel?> getExpense(String expenseId) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final doc = await _firestore.collection('expenses').doc(expenseId).get();
      if (doc.exists && doc.data()?['userId'] == _currentUserId) {
        return ExpenseModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get transaction: $e');
    }
  }

  Stream<List<ExpenseModel>> getExpensesStream({
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  }) {
    if (_currentUserId == null) {
      return Stream.error('User not authenticated');
    }

    try {
      // Base query without orderBy to avoid composite index requirement.
      Query query = _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId);

      if (category != null && category.isNotEmpty) {
        query = query.where('category', isEqualTo: category);
      }

      if (startDate != null) {
        query = query.where('date', isGreaterThanOrEqualTo: startDate);
      }

      if (endDate != null) {
        query = query.where('date', isLessThanOrEqualTo: endDate);
      }

      // Do not use limit here; we will limit after sorting client-side
      // to avoid index requirements with orderBy.

      Stream<List<ExpenseModel>> base = query.snapshots().map((snapshot) {
        final items = snapshot.docs
            .map((doc) => ExpenseModel.fromFirestore(doc))
            .toList();
        // Sort by date desc client-side
        items.sort((a, b) => b.date.compareTo(a.date));
        if (limit != null && items.length > limit) {
          return items.take(limit).toList();
        }
        return items;
      });

      // Fallback path: if Firestore still requires composite index for multi-field
      // filters, fetch by userId only and filter client-side.
      return base.handleError((error) async* {
        if (error is FirebaseException && error.code == 'failed-precondition') {
          final fallbackSnap = await _firestore
              .collection('expenses')
              .where('userId', isEqualTo: _currentUserId)
              .snapshots()
              .first;
          var items = fallbackSnap.docs
              .map((d) => ExpenseModel.fromFirestore(d))
              .toList();
          if (category != null && category.isNotEmpty) {
            items = items.where((e) => e.category == category).toList();
          }
          if (startDate != null) {
            items = items.where((e) => e.date.isAfter(startDate) || e.date.isAtSameMomentAs(startDate)).toList();
          }
          if (endDate != null) {
            items = items.where((e) => e.date.isBefore(endDate) || e.date.isAtSameMomentAs(endDate)).toList();
          }
          items.sort((a, b) => b.date.compareTo(a.date));
          if (limit != null && items.length > limit) {
            items = items.take(limit).toList();
          }
          yield items;
          return;
        }
        throw error;
      });
    } catch (e) {
      return Stream.error('Failed to get transactions: $e');
    }
  }

  Future<List<ExpenseModel>> getExpenses({
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    String? searchQuery,
  }) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      // Always use the simple query first to avoid index issues
      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();
          
      List<ExpenseModel> expenses = snapshot.docs
          .map((doc) => ExpenseModel.fromFirestore(doc))
          .toList();

      // Apply filters client-side
      if (category != null && category.isNotEmpty) {
        expenses = expenses.where((e) => e.category == category).toList();
      }
      
      if (startDate != null) {
        expenses = expenses.where((e) => 
          e.date.isAfter(startDate) || e.date.isAtSameMomentAs(startDate)
        ).toList();
      }
      
      if (endDate != null) {
        expenses = expenses.where((e) => 
          e.date.isBefore(endDate) || e.date.isAtSameMomentAs(endDate)
        ).toList();
      }

      // Apply search filter if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        expenses = expenses.where((expense) {
          return expense.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
              expense.description.toLowerCase().contains(searchQuery.toLowerCase()) ||
              expense.category.toLowerCase().contains(searchQuery.toLowerCase());
        }).toList();
      }

      // Client-side sort and optional limit
      expenses.sort((a, b) => b.date.compareTo(a.date));
      if (limit != null && expenses.length > limit) {
        expenses = expenses.take(limit).toList();
      }

      return expenses;
    } catch (e) {
      throw Exception('Failed to get transactions: $e');
    }
  }

  Future<double> getTotalExpenses({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
  }) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      Query query = _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId);

      if (category != null && category.isNotEmpty) {
        query = query.where('category', isEqualTo: category);
      }

      if (startDate != null) {
        query = query.where('date', isGreaterThanOrEqualTo: startDate);
      }

      if (endDate != null) {
        query = query.where('date', isLessThanOrEqualTo: endDate);
      }

      final snapshot = await query.get();
      double total = 0;
      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        total += expense.amount;
      }
      return total;
    } catch (e) {
      throw Exception('Failed to get total transactions: $e');
    }
  }

  Future<Map<String, double>> getExpensesByCategory({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      Query query = _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId);

      if (startDate != null) {
        query = query.where('date', isGreaterThanOrEqualTo: startDate);
      }

      if (endDate != null) {
        query = query.where('date', isLessThanOrEqualTo: endDate);
      }

      final snapshot = await query.get();
      Map<String, double> categoryTotals = {};

      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
      }

      return categoryTotals;
    } catch (e) {
      throw Exception('Failed to get transaction by category: $e');
    }
  }
}
