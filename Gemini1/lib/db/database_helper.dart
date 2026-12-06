import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/transaction_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('budget_app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertTransaction(TransactionItem item) async {
    final db = await instance.database;
    return await db.insert('transactions', item.toMap());
  }

  Future<List<TransactionItem>> getAllTransactions() async {
    final db = await instance.database;
    final result = await db.query(
      'transactions',
      orderBy: 'id DESC',
    );
    return result.map((map) => TransactionItem.fromMap(map)).toList();
  }

  /// جلب كل المعاملات بترتيبها الزمني الأصلي (للحفاظ على نفس الترتيب عند الاستعادة)
  Future<List<TransactionItem>> getAllTransactionsOldestFirst() async {
    final db = await instance.database;
    final result = await db.query(
      'transactions',
      orderBy: 'id ASC',
    );
    return result.map((map) => TransactionItem.fromMap(map)).toList();
  }

  /// استيراد قائمة معاملات من النسخة الاحتياطية (دمج أو استبدال كامل داخل Transaction آمنة)
  Future<void> importTransactions(
    List<TransactionItem> items, {
    required bool replaceExisting,
  }) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      if (replaceExisting) {
        await txn.delete('transactions');
      }
      for (final item in items) {
        await txn.insert('transactions', item.toBackupMap());
      }
    });
  }

  Future<int> deleteTransaction(int id) async {
    final db = await instance.database;
    return await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, double>> getTotals() async {
    final db = await instance.database;
    final incomeResult = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE type = 'income'",
    );
    final expenseResult = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE type = 'expense'",
    );

    final totalIncome = (incomeResult.first['total'] as num).toDouble();
    final totalExpense = (expenseResult.first['total'] as num).toDouble();
    final balance = totalIncome - totalExpense;

    return {
      'income': totalIncome,
      'expense': totalExpense,
      'balance': balance,
    };
  }

  /// إجماليات الشهر الحالي (إيرادات، مصروفات، وصافي رصيد الشهر)
  Future<Map<String, double>> getCurrentMonthTotals() async {
    final db = await instance.database;
    final currentMonthPrefix = DateFormat('yyyy-MM').format(DateTime.now());

    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM transactions
      WHERE substr(created_at, 1, 7) = ?
    ''', [currentMonthPrefix]);

    final income = (rows.first['total_income'] as num).toDouble();
    final expense = (rows.first['total_expense'] as num).toDouble();
    final net = income - expense;

    return {
      'income': income,
      'expense': expense,
      'net': net,
    };
  }

  /// تجميع الإيرادات والمصروفات والصافي لكل شهر (مرتب من الأحدث للأقدم)
  Future<List<MonthlySummary>> getMonthlySummaries() async {
    final db = await instance.database;
    final rows = await db.rawQuery('''
      SELECT
        substr(created_at, 1, 7) AS month_key,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM transactions
      GROUP BY substr(created_at, 1, 7)
      ORDER BY month_key DESC
    ''');

    return rows.map((row) {
      return MonthlySummary(
        monthKey: (row['month_key'] as String?) ?? '',
        income: (row['total_income'] as num).toDouble(),
        expense: (row['total_expense'] as num).toDouble(),
      );
    }).toList();
  }
}
