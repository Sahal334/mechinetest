import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseProvider {
  static final DatabaseProvider _instance = DatabaseProvider._internal();
  factory DatabaseProvider() => _instance;
  DatabaseProvider._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'expense_manager.db');

    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL,
        note TEXT,
        type TEXT NOT NULL CHECK(type IN ('credit', 'debit')),
        category_id TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('categories');
  }

  Future<int> insertCategory(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(
      'categories',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;
    return await db.query(
      'categories',
      where: 'is_deleted = ?',
      whereArgs: [0],
    );
  }

  Future<List<Map<String, dynamic>>> getUnsyncedCategories() async {
    final db = await database;
    return await db.query(
      'categories',
      where: 'is_synced = ? AND is_deleted = ?',
      whereArgs: [0, 0],
    );
  }

  Future<List<Map<String, dynamic>>> getDeletedCategories() async {
    final db = await database;
    return await db.query(
      'categories',
      where: 'is_deleted = ?',
      whereArgs: [1],
    );
  }

  Future<int> softDeleteCategory(String id) async {
    final db = await database;
    return await db.update(
      'categories',
      {'is_deleted': 1, 'is_synced': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> hardDeleteCategories(List<String> ids) async {
    final db = await database;
    final placeholders = ids.map((_) => '?').join(',');
    return await db.rawDelete(
      'DELETE FROM categories WHERE id IN ($placeholders)',
      ids,
    );
  }

  Future<int> markCategoriesSynced(List<String> ids) async {
    final db = await database;
    final placeholders = ids.map((_) => '?').join(',');
    return await db.rawUpdate(
      'UPDATE categories SET is_synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  Future<int> insertTransaction(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(
      'transactions',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getTransactionsWithCategory() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT t.*, c.name as category_name
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.is_deleted = 0
      ORDER BY t.timestamp DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getRecentTransactions({
    int limit = 10,
  }) async {
    final db = await database;
    return await db.rawQuery(
      '''
      SELECT t.*, c.name as category_name
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.is_deleted = 0
      ORDER BY t.timestamp DESC
      LIMIT ?
    ''',
      [limit],
    );
  }

  Future<List<Map<String, dynamic>>> getUnsyncedTransactions() async {
    final db = await database;
    return await db.query(
      'transactions',
      where: 'is_synced = ? AND is_deleted = ?',
      whereArgs: [0, 0],
    );
  }

  Future<List<Map<String, dynamic>>> getDeletedTransactions() async {
    final db = await database;
    return await db.query(
      'transactions',
      where: 'is_deleted = ?',
      whereArgs: [1],
    );
  }

  Future<int> softDeleteTransaction(String id) async {
    final db = await database;
    return await db.update(
      'transactions',
      {'is_deleted': 1, 'is_synced': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> hardDeleteTransactions(List<String> ids) async {
    final db = await database;
    final placeholders = ids.map((_) => '?').join(',');
    return await db.rawDelete(
      'DELETE FROM transactions WHERE id IN ($placeholders)',
      ids,
    );
  }

  Future<int> markTransactionsSynced(List<String> ids) async {
    final db = await database;
    final placeholders = ids.map((_) => '?').join(',');
    return await db.rawUpdate(
      'UPDATE transactions SET is_synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  Future<double> getMonthlyDebitTotal() async {
    final db = await database;
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1).toIso8601String();
    final endOfMonth = DateTime(now.year, now.month + 1, 1).toIso8601String();

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE type = 'debit' AND is_deleted = 0
        AND timestamp >= ? AND timestamp < ?
    ''',
      [startOfMonth, endOfMonth],
    );

    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalIncome() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE type = 'credit' AND is_deleted = 0
    ''');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalExpense() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE type = 'debit' AND is_deleted = 0
    ''');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
