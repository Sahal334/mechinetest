import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/database_provider.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final DatabaseProvider _db = DatabaseProvider();
  static const String _baseUrl = 'https://appskilltest.zybotech.in';

  Future<void> insertTransaction(TransactionModel transaction) async {
    await _db.insertTransaction(transaction.toMap());
  }

  Future<List<TransactionModel>> getAllTransactions() async {
    final maps = await _db.getTransactionsWithCategory();
    return maps.map((map) => TransactionModel.fromMap(map)).toList();
  }

  Future<List<TransactionModel>> getRecentTransactions({int limit = 10}) async {
    final maps = await _db.getRecentTransactions(limit: limit);
    return maps.map((map) => TransactionModel.fromMap(map)).toList();
  }

  Future<void> softDeleteTransaction(String id) async {
    await _db.softDeleteTransaction(id);
  }

  Future<List<TransactionModel>> getUnsyncedTransactions() async {
    final maps = await _db.getUnsyncedTransactions();
    return maps.map((map) => TransactionModel.fromMap(map)).toList();
  }

  Future<List<TransactionModel>> getDeletedTransactions() async {
    final maps = await _db.getDeletedTransactions();
    return maps.map((map) => TransactionModel.fromMap(map)).toList();
  }

  Future<void> hardDeleteTransactions(List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.hardDeleteTransactions(ids);
  }

  Future<void> markTransactionsSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.markTransactionsSynced(ids);
  }

  Future<double> getMonthlyDebitTotal() async {
    return await _db.getMonthlyDebitTotal();
  }

  Future<double> getTotalIncome() async {
    return await _db.getTotalIncome();
  }

  Future<double> getTotalExpense() async {
    return await _db.getTotalExpense();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<bool> syncTransactionsToCloud(
    List<TransactionModel> transactions,
  ) async {
    if (transactions.isEmpty) return true;
    final token = await _getToken();

    final response = await http.post(
      Uri.parse('$_baseUrl/transactions/add/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({
        'transactions': transactions.map((t) => t.toJson()).toList(),
      }),
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> deleteFromCloud(List<String> ids) async {
    if (ids.isEmpty) return true;
    final token = await _getToken();

    final response = await http.delete(
      Uri.parse('$_baseUrl/transactions/delete/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({'ids': ids}),
    );

    return response.statusCode == 200;
  }

  Future<void> pullFromCloud() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$_baseUrl/transactions/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
    );

    if (response.statusCode != 200) {
      return;
    }

    final categoryRows = await _db.getCategories();
    final Map<String, String> categoryNameToId = {
      for (final row in categoryRows)
        (row['name'] as String): (row['id'] as String),
    };

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> txJson =
        (decoded['transactions'] as List<dynamic>? ?? const []);

    for (final item in txJson) {
      final map = item as Map<String, dynamic>;

      final String id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final String type = map['type']?.toString() ?? '';
      final num? amountNum = map['amount'] as num?;
      if (amountNum == null || (type != 'credit' && type != 'debit')) {
        continue;
      }

      final String categoryName = map['category']?.toString() ?? '';
      final String categoryId = categoryNameToId[categoryName] ?? '';

      final String timestamp =
          map['timestamp']?.toString() ?? DateTime.now().toIso8601String();

      final tx = TransactionModel(
        id: id,
        amount: amountNum.toDouble(),
        note: (map['note']?.toString() ?? ''),
        type: type,
        categoryId: categoryId,
        isSynced: true,
        isDeleted: false,
        timestamp: timestamp,
      );

      await _db.insertTransaction(tx.toMap());
    }
  }
}
