import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Tx {
  final int? id;
  final bool isIncome;
  final double amount;
  final String note;
  final DateTime date;
  Tx({this.id, required this.isIncome, required this.amount, required this.note, required this.date});

  Map<String, Object?> toMap() => {
        'type': isIncome ? 1 : 0,
        'amount': amount,
        'note': note,
        'date': date.millisecondsSinceEpoch,
      };

  factory Tx.fromMap(Map<String, Object?> m) => Tx(
        id: m['id'] as int,
        isIncome: m['type'] == 1,
        amount: (m['amount'] as num).toDouble(),
        note: (m['note'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
      );
}

class DB {
  static Database? _db;

  static Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'ledger.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE tx(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type INTEGER NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date INTEGER NOT NULL)''');
    });
    return _db!;
  }

  static Future<void> insert(Tx t) async =>
      (await _database).insert('tx', t.toMap());

  static Future<void> update(Tx t) async => (await _database)
      .update('tx', t.toMap(), where: 'id=?', whereArgs: [t.id]);

  static Future<void> delete(int id) async =>
      (await _database).delete('tx', where: 'id=?', whereArgs: [id]);

  /// المعاملات داخل الفترة [from, to)
  static Future<List<Tx>> between(DateTime from, DateTime to) async {
    final rows = await (await _database).query('tx',
        where: 'date>=? AND date<?',
        whereArgs: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
        orderBy: 'date DESC');
    return rows.map(Tx.fromMap).toList();
  }

  /// صافي الرصيد قبل تاريخ معين
  static Future<double> balanceBefore(DateTime d) async {
    final r = await (await _database).rawQuery(
        'SELECT COALESCE(SUM(CASE WHEN type=1 THEN amount ELSE -amount END),0) AS b FROM tx WHERE date<?',
        [d.millisecondsSinceEpoch]);
    return (r.first['b'] as num).toDouble();
  }

  /// إجماليات كل شهر (الأحدث أولًا)
  static Future<List<Map<String, Object?>>> monthly() async {
    return (await _database).rawQuery(
        "SELECT strftime('%Y-%m', date/1000, 'unixepoch', 'localtime') AS m, "
        "SUM(CASE WHEN type=1 THEN amount ELSE 0 END) AS inc, "
        "SUM(CASE WHEN type=0 THEN amount ELSE 0 END) AS exp "
        "FROM tx GROUP BY m ORDER BY m DESC");
  }

  static Future<List<Tx>> all() async {
    final rows = await (await _database).query('tx', orderBy: 'date ASC');
    return rows.map(Tx.fromMap).toList();
  }

  /// استعادة نسخة احتياطية: replace=true يحذف الموجود، وغير ذلك يدمج ويتجاهل المكرر
  static Future<int> restore(List<Tx> items, {required bool replace}) async {
    final db = await _database;
    return db.transaction((txn) async {
      if (replace) await txn.delete('tx');
      var added = 0;
      for (final t in items) {
        if (!replace) {
          final ex = await txn.query('tx',
              where: 'type=? AND amount=? AND note=? AND date=?',
              whereArgs: [t.isIncome ? 1 : 0, t.amount, t.note, t.date.millisecondsSinceEpoch],
              limit: 1);
          if (ex.isNotEmpty) continue;
        }
        await txn.insert('tx', t.toMap());
        added++;
      }
      return added;
    });
  }
}
