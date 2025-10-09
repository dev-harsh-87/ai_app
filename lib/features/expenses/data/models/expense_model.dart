import 'package:equatable/equatable.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseModel extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String description;
  final double amount;
  final String category;
  final String transactionType; // 'Debit' or 'Credit'
  final DateTime date;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? imageUrl;

  const ExpenseModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.amount,
    required this.category,
    required this.transactionType,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
  });

  factory ExpenseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExpenseModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      category: data['category'] ?? '',
      transactionType: data['transactionType'] ?? 'Debit',
      date: (data['date'] as Timestamp).toDate(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      imageUrl: data['imageUrl'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'amount': amount,
      'category': category,
      'transactionType': transactionType,
      'date': Timestamp.fromDate(date),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'imageUrl': imageUrl,
    };
  }

  ExpenseModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    double? amount,
    String? category,
    String? transactionType,
    DateTime? date,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? imageUrl,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      transactionType: transactionType ?? this.transactionType,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        description,
        amount,
        category,
        transactionType,
        date,
        createdAt,
        updatedAt,
        imageUrl,
      ];
}

class TransactionType {
  static const String debit = 'Debit';
  static const String credit = 'Credit';
  
  static const List<String> types = [debit, credit];
}

class ExpenseCategory {
  static const String food = 'Food';
  static const String transportation = 'Transportation';
  static const String shopping = 'Shopping';
  static const String entertainment = 'Entertainment';
  static const String bills = 'Bills';
  static const String healthcare = 'Healthcare';
  static const String education = 'Education';
  static const String travel = 'Travel';
  static const String other = 'Other';

  static const List<String> categories = [
    food,
    transportation,
    shopping,
    entertainment,
    bills,
    healthcare,
    education,
    travel,
    other,
  ];

  static String getIcon(String category) {
    switch (category) {
      case food:
        return '🍔';
      case transportation:
        return '🚗';
      case shopping:
        return '🛒';
      case entertainment:
        return '🎬';
      case bills:
        return '💡';
      case healthcare:
        return '🏥';
      case education:
        return '📚';
      case travel:
        return '✈️';
      default:
        return '📝';
    }
  }
}
