import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/transaction.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'keuangan.db';
  static const _dbVersion = 1;
  static const table = 'transactions';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_transactions_date ON $table(date DESC)');
    await db.execute('CREATE INDEX idx_transactions_type ON $table(type)');
  }

  Future<int> insertTransaction(TransactionModel tx) async {
    final db = await database;
    return db.insert(table, tx.toMap()..remove('id'));
  }

  Future<int> updateTransaction(TransactionModel tx) async {
    final db = await database;
    return db.update(
      table,
      tx.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TransactionModel>> getTransactions({
    String? month, // 'yyyy-MM'
    String? type, // 'income' | 'expense' | null = all
    String? query,
    int? limit,
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <Object>[];

    if (month != null && month.isNotEmpty) {
      where.add("date LIKE ?");
      args.add('$month%');
    }
    if (type != null && type.isNotEmpty && type != 'all') {
      where.add('type = ?');
      args.add(type);
    }
    if (query != null && query.trim().isNotEmpty) {
      where.add('(note LIKE ? OR category LIKE ?)');
      final q = '%${query.trim()}%';
      args.add(q);
      args.add(q);
    }

    final rows = await db.query(
      table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC, created_at DESC',
      limit: limit,
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<Map<String, double>> getMonthSummary(String month) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT type, SUM(amount) as total
      FROM $table
      WHERE date LIKE ?
      GROUP BY type
    ''', ['$month%']);

    double income = 0;
    double expense = 0;
    for (final row in rows) {
      final type = row['type'] as String;
      final total = (row['total'] as num?)?.toDouble() ?? 0;
      if (type == 'income') income = total;
      if (type == 'expense') expense = total;
    }
    return {
      'income': income,
      'expense': expense,
      'balance': income - expense,
    };
  }

  Future<List<Map<String, Object?>>> getCategoryBreakdown(
    String month, {
    String type = 'expense',
  }) async {
    final db = await database;
    return db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM $table
      WHERE date LIKE ? AND type = ?
      GROUP BY category
      ORDER BY total DESC
    ''', ['$month%', type]);
  }

  Future<List<String>> getAvailableMonths() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT substr(date, 1, 7) as month
      FROM $table
      ORDER BY month DESC
    ''');
    return rows.map((r) => r['month'] as String).toList();
  }
}
