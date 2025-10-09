import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../expenses/data/models/expense_model.dart';

class AnalyticsRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;

  Future<Map<String, double>> getDailyExpenses(DateTime date) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      Map<String, double> categoryTotals = {};
      double totalAmount = 0;

      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        if (expense.date.isBefore(startOfDay) || expense.date.isAfter(endOfDay)) continue;
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
        totalAmount += expense.amount;
      }

      categoryTotals['Total'] = totalAmount;
      return categoryTotals;
    } catch (e) {
      throw Exception('Failed to get daily expenses: $e');
    }
  }

  Future<Map<String, double>> getWeeklyExpenses(DateTime startOfWeek) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final endOfWeek = startOfWeek.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      Map<String, double> categoryTotals = {};
      double totalAmount = 0;

      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        // Filter by date range for weekly expenses
        if (expense.date.isBefore(startOfWeek) || expense.date.isAfter(endOfWeek)) continue;
        
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
        totalAmount += expense.amount;
      }

      categoryTotals['Total'] = totalAmount;
      return categoryTotals;
    } catch (e) {
      throw Exception('Failed to get weekly expenses: $e');
    }
  }

  Future<Map<String, double>> getMonthlyExpenses(int year, int month) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final startOfMonth = DateTime(year, month, 1);
      final endOfMonth = DateTime(year, month + 1, 0, 23, 59, 59);

      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      Map<String, double> categoryTotals = {};
      double totalAmount = 0;

      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        // Filter by date range for monthly expenses
        if (expense.date.isBefore(startOfMonth) || expense.date.isAfter(endOfMonth)) continue;
        
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
        totalAmount += expense.amount;
      }

      categoryTotals['Total'] = totalAmount;
      return categoryTotals;
    } catch (e) {
      throw Exception('Failed to get monthly expenses: $e');
    }
  }

  Future<Map<String, double>> getYearlyExpenses(int year) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final startOfYear = DateTime(year, 1, 1);
      final endOfYear = DateTime(year, 12, 31, 23, 59, 59);

      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      Map<String, double> categoryTotals = {};
      double totalAmount = 0;

      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        // Filter by date range for yearly expenses
        if (expense.date.isBefore(startOfYear) || expense.date.isAfter(endOfYear)) continue;
        
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
        totalAmount += expense.amount;
      }

      categoryTotals['Total'] = totalAmount;
      return categoryTotals;
    } catch (e) {
      throw Exception('Failed to get yearly expenses: $e');
    }
  }

  Future<Map<String, double>> getCategoryExpenses({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();
      Map<String, double> categoryTotals = {};

      for (final doc in snapshot.docs) {
        final expense = ExpenseModel.fromFirestore(doc);
        if (startDate != null && expense.date.isBefore(startDate)) continue;
        if (endDate != null && expense.date.isAfter(endDate)) continue;
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
      }

      return categoryTotals;
    } catch (e) {
      throw Exception('Failed to get category expenses: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getExpenseTrends({
    required DateTime startDate,
    required DateTime endDate,
    required String period, // 'daily', 'weekly', 'monthly'
  }) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final snapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      List<Map<String, dynamic>> trends = [];
      Map<String, double> periodTotals = {};

      final docs = snapshot.docs
          .map((d) => ExpenseModel.fromFirestore(d))
          .where((e) => (e.date.isAfter(startDate) || e.date.isAtSameMomentAs(startDate)) &&
                        (e.date.isBefore(endDate) || e.date.isAtSameMomentAs(endDate)))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      for (final expense in docs) {
        String periodKey;

        switch (period) {
          case 'daily':
            periodKey = '${expense.date.year}-${expense.date.month.toString().padLeft(2, '0')}-${expense.date.day.toString().padLeft(2, '0')}';
            break;
          case 'weekly':
            final weekStart = expense.date.subtract(Duration(days: expense.date.weekday - 1));
            periodKey = '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
            break;
          case 'monthly':
            periodKey = '${expense.date.year}-${expense.date.month.toString().padLeft(2, '0')}';
            break;
          default:
            periodKey = '${expense.date.year}-${expense.date.month.toString().padLeft(2, '0')}-${expense.date.day.toString().padLeft(2, '0')}';
        }

        periodTotals[periodKey] = (periodTotals[periodKey] ?? 0) + expense.amount;
      }

      periodTotals.forEach((key, value) {
        trends.add({
          'period': key,
          'amount': value,
        });
      });

      trends.sort((a, b) => a['period'].compareTo(b['period']));
      return trends;
    } catch (e) {
      throw Exception('Failed to get expense trends: $e');
    }
  }

  String _getDayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }
}
