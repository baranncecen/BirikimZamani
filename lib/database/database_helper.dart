import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Test ortami icin ozel veritabani enjekte edebilme destegi
  static void setTestDatabase(Database db) {
    _database = db;
  }

  Future<Database> _initDatabase() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, 'birikim_zamani_v1.db');
    return await openDatabase(
      dbPath,
      version: 1,
      onCreate: createSchema,
    );
  }

  static Future<void> createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance_kurus INTEGER NOT NULL,
        credit_limit_kurus INTEGER NOT NULL DEFAULT 0,
        due_day INTEGER,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        monthly_budget_limit_kurus INTEGER NOT NULL DEFAULT 0,
        is_discretionary INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount_kurus INTEGER NOT NULL,
        date TEXT NOT NULL,
        description TEXT NOT NULL,
        account_id TEXT NOT NULL,
        target_account_id TEXT,
        category_id TEXT,
        related_debt_id TEXT,
        related_goal_id TEXT,
        is_recurring INTEGER NOT NULL DEFAULT 0,
        recurring_day INTEGER,
        idempotency_key TEXT NOT NULL UNIQUE
      )
    ''');

    await db.execute('''
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        total_amount_kurus INTEGER NOT NULL,
        paid_amount_kurus INTEGER NOT NULL DEFAULT 0,
        monthly_installment_kurus INTEGER NOT NULL DEFAULT 0,
        payment_date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        linked_cc_account_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE savings_goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        target_amount_kurus INTEGER NOT NULL,
        current_amount_kurus INTEGER NOT NULL DEFAULT 0,
        target_date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_rules (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        is_income INTEGER NOT NULL,
        amount_kurus INTEGER NOT NULL,
        day_of_month INTEGER NOT NULL,
        account_id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        last_applied_ym TEXT
      )
    ''');

    // Varsayilan kategorileri yukle
    final batch = db.batch();
    for (final cat in CategoryModel.defaultCategories()) {
      batch.insert('categories', cat.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  // --- ACCOUNTS CRUD ---
  Future<List<AccountModel>> getAccounts() async {
    final db = await database;
    final rows = await db.query('accounts', orderBy: 'created_at ASC');
    return rows.map(AccountModel.fromMap).toList();
  }

  Future<void> upsertAccount(AccountModel account) async {
    final db = await database;
    await db.insert('accounts', account.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteAccount(String id) async {
    final db = await database;
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  // --- CATEGORIES CRUD ---
  Future<List<CategoryModel>> getCategories() async {
    final db = await database;
    final rows = await db.query('categories');
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<void> upsertCategory(CategoryModel category) async {
    final db = await database;
    await db.insert('categories', category.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCategory(String id) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // --- TRANSACTIONS CRUD ---
  Future<List<TransactionModel>> getTransactions() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'date DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<bool> existsIdempotencyKey(String key) async {
    final db = await database;
    final rows = await db.query('transactions', where: 'idempotency_key = ?', whereArgs: [key], limit: 1);
    return rows.isNotEmpty;
  }

  Future<void> insertTransaction(TransactionModel tx) async {
    final db = await database;
    await db.insert('transactions', tx.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<void> updateTransactionRecord(TransactionModel tx) async {
    final db = await database;
    await db.update('transactions', tx.toMap(), where: 'id = ?', whereArgs: [tx.id]);
  }

  Future<void> deleteTransactionRecord(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // --- DEBTS CRUD ---
  Future<List<DebtModel>> getDebts() async {
    final db = await database;
    final rows = await db.query('debts', orderBy: 'payment_date ASC');
    return rows.map(DebtModel.fromMap).toList();
  }

  Future<void> upsertDebt(DebtModel debt) async {
    final db = await database;
    await db.insert('debts', debt.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteDebt(String id) async {
    final db = await database;
    await db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }

  // --- SAVINGS GOALS CRUD ---
  Future<List<SavingsGoalModel>> getSavingsGoals() async {
    final db = await database;
    final rows = await db.query('savings_goals', orderBy: 'target_date ASC');
    return rows.map(SavingsGoalModel.fromMap).toList();
  }

  Future<void> upsertSavingsGoal(SavingsGoalModel goal) async {
    final db = await database;
    await db.insert('savings_goals', goal.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSavingsGoal(String id) async {
    final db = await database;
    await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  // --- RECURRING RULES CRUD ---
  Future<List<RecurringRuleModel>> getRecurringRules() async {
    final db = await database;
    final rows = await db.query('recurring_rules', orderBy: 'day_of_month ASC');
    return rows.map(RecurringRuleModel.fromMap).toList();
  }

  Future<void> upsertRecurringRule(RecurringRuleModel rule) async {
    final db = await database;
    await db.insert('recurring_rules', rule.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteRecurringRule(String id) async {
    final db = await database;
    await db.delete('recurring_rules', where: 'id = ?', whereArgs: [id]);
  }

  // --- JSON FULL EXPORT & RESTORE + AUTO LOCAL BACKUP (Bolum 1 & 15) ---
  Future<Map<String, dynamic>> exportAllToMap(Map<String, dynamic> settingsMap) async {
    final accounts = await getAccounts();
    final categories = await getCategories();
    final transactions = await getTransactions();
    final debts = await getDebts();
    final goals = await getSavingsGoals();
    final rules = await getRecurringRules();

    return {
      'app': 'BIRIKIM_ZAMANI',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': settingsMap,
      'accounts': accounts.map((e) => e.toMap()).toList(),
      'categories': categories.map((e) => e.toMap()).toList(),
      'transactions': transactions.map((e) => e.toMap()).toList(),
      'debts': debts.map((e) => e.toMap()).toList(),
      'savings_goals': goals.map((e) => e.toMap()).toList(),
      'recurring_rules': rules.map((e) => e.toMap()).toList(),
    };
  }

  Future<void> triggerAutoLocalBackup(Map<String, dynamic> settingsMap) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory(p.join(docsDir.path, 'auto_backups'));
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }
      final payload = await exportAllToMap(settingsMap);
      final latestFile = File(p.join(backupDir.path, 'birikim_zamani_otomatik_yedek.json'));
      await latestFile.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    } catch (_) {
      // Test ortaminda path_provider bulunmadiginda sessizce gecilir
    }
  }

  Future<Map<String, dynamic>?> restoreFromJsonString(String jsonContent) async {
    final decoded = jsonDecode(jsonContent) as Map<String, dynamic>;
    if (decoded['app'] != 'BIRIKIM_ZAMANI') {
      throw const FormatException('Geçersiz Birikim Zamanı yedek dosyası.');
    }

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('debts');
      await txn.delete('savings_goals');
      await txn.delete('recurring_rules');
      await txn.delete('accounts');
      await txn.delete('categories');

      for (final item in (decoded['categories'] as List<dynamic>? ?? [])) {
        await txn.insert('categories', Map<String, dynamic>.from(item as Map));
      }
      for (final item in (decoded['accounts'] as List<dynamic>? ?? [])) {
        await txn.insert('accounts', Map<String, dynamic>.from(item as Map));
      }
      for (final item in (decoded['debts'] as List<dynamic>? ?? [])) {
        await txn.insert('debts', Map<String, dynamic>.from(item as Map));
      }
      for (final item in (decoded['savings_goals'] as List<dynamic>? ?? [])) {
        await txn.insert('savings_goals', Map<String, dynamic>.from(item as Map));
      }
      for (final item in (decoded['recurring_rules'] as List<dynamic>? ?? [])) {
        await txn.insert('recurring_rules', Map<String, dynamic>.from(item as Map));
      }
      for (final item in (decoded['transactions'] as List<dynamic>? ?? [])) {
        await txn.insert('transactions', Map<String, dynamic>.from(item as Map));
      }
    });

    return decoded['settings'] as Map<String, dynamic>?;
  }
}
