import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../services/financial_calculator.dart';
import '../services/notification_service.dart';
import '../utils/money_utils.dart';

class FinanceProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  UserSettingsModel _settings = const UserSettingsModel();
  UserSettingsModel get settings => _settings;

  List<AccountModel> _accounts = [];
  List<AccountModel> get accounts => List.unmodifiable(_accounts);

  List<CategoryModel> _categories = [];
  List<CategoryModel> get categories => List.unmodifiable(_categories);

  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);

  List<DebtModel> _debts = [];
  List<DebtModel> get debts => List.unmodifiable(_debts);

  List<SavingsGoalModel> _goals = [];
  List<SavingsGoalModel> get goals => List.unmodifiable(_goals);

  List<RecurringRuleModel> _recurringRules = [];
  List<RecurringRuleModel> get recurringRules => List.unmodifiable(_recurringRules);

  FinancialSummary get summary => FinancialCalculator.computeSummary(
        accounts: _accounts,
        transactions: _transactions,
        debts: _debts,
        goals: _goals,
        recurringRules: _recurringRules,
        salaryDay: _settings.salaryDay,
        now: DateTime.now(),
      );

  MonthEndSimulationResult get simulation => FinancialCalculator.simulateMonthEnd(
        summary: summary,
        now: DateTime.now(),
      );

  List<CategoryBudgetStatus> get categoryBudgets => FinancialCalculator.computeCategoryBudgets(
        categories: _categories,
        transactions: _transactions,
        now: DateTime.now(),
      );

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSettings = prefs.getString('birikim_zamani_settings');
    if (rawSettings != null) {
      _settings = UserSettingsModel.fromMap(jsonDecode(rawSettings) as Map<String, dynamic>);
    }

    await reloadFromDatabase();
    await _applyDueRecurringRules();

    if (_settings.notificationsEnabled) {
      try {
        await NotificationService.instance.init();
        await _scheduleUpcomingReminders();
      } catch (_) {}
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> reloadFromDatabase() async {
    _accounts = await _db.getAccounts();
    _categories = await _db.getCategories();
    if (_categories.isEmpty) {
      for (final c in CategoryModel.defaultCategories()) {
        await _db.upsertCategory(c);
      }
      _categories = await _db.getCategories();
    }
    _transactions = await _db.getTransactions();
    _debts = await _db.getDebts();
    _goals = await _db.getSavingsGoals();
    _recurringRules = await _db.getRecurringRules();
  }

  Future<void> updateSettings(UserSettingsModel newSettings) async {
    _settings = newSettings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('birikim_zamani_settings', jsonEncode(_settings.toMap()));
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  /// Ilk Kurulum Sihirbazi tamamlama (Bolum 16)
  Future<void> completeOnboarding({
    required int salaryDay,
    required int monthlySalaryKurus,
    required int initialCashKurus,
    required String? bankName,
    required int initialBankKurus,
    required String? creditCardName,
    required int initialCcDebtKurus,
    required int initialCcLimitKurus,
    required int monthlyLoanInstallmentKurus,
    required int totalLoanDebtKurus,
    required int regularMonthlyBillsKurus,
    required String? goalTitle,
    required int goalTargetKurus,
  }) async {
    final now = DateTime.now();

    // 1. Nakit Hesabi olustur
    final cashId = _uuid.v4();
    await _db.upsertAccount(
      AccountModel(
        id: cashId,
        name: 'Nakit Cüzdan',
        type: AccountType.cash,
        balanceKurus: initialCashKurus,
        createdAt: now,
      ),
    );

    // 2. Banka Hesabi olustur
    final bankId = _uuid.v4();
    await _db.upsertAccount(
      AccountModel(
        id: bankId,
        name: (bankName != null && bankName.trim().isNotEmpty) ? bankName.trim() : 'Ana Banka Hesabı',
        type: AccountType.bank,
        balanceKurus: initialBankKurus,
        createdAt: now,
      ),
    );

    // 3. Birikim Hesabi olustur
    final savId = _uuid.v4();
    await _db.upsertAccount(
      AccountModel(
        id: savId,
        name: 'Birikim Hesabı',
        type: AccountType.savings,
        balanceKurus: 0,
        createdAt: now,
      ),
    );

    // 4. Kredi Karti varsa olustur
    if (initialCcDebtKurus > 0 || initialCcLimitKurus > 0 || (creditCardName != null && creditCardName.trim().isNotEmpty)) {
      final ccId = _uuid.v4();
      await _db.upsertAccount(
        AccountModel(
          id: ccId,
          name: (creditCardName != null && creditCardName.trim().isNotEmpty) ? creditCardName.trim() : 'Kredi Kartım',
          type: AccountType.creditCard,
          balanceKurus: initialCcDebtKurus,
          creditLimitKurus: initialCcLimitKurus > 0 ? initialCcLimitKurus : (initialCcDebtKurus * 2),
          dueDay: 15,
          createdAt: now,
        ),
      );
    }

    // 5. Duzenli Maas Geliri kurali ekle
    if (monthlySalaryKurus > 0) {
      await _db.upsertRecurringRule(
        RecurringRuleModel(
          id: _uuid.v4(),
          title: 'Aylık Net Maaş',
          isIncome: true,
          amountKurus: monthlySalaryKurus,
          dayOfMonth: salaryDay,
          accountId: bankId,
          categoryId: 'inc_maas',
          lastAppliedYearMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
        ),
      );
    }

    // 6. Duzenli gider varsa ekle
    if (regularMonthlyBillsKurus > 0) {
      await _db.upsertRecurringRule(
        RecurringRuleModel(
          id: _uuid.v4(),
          title: 'Düzenli Sabit Giderler',
          isIncome: false,
          amountKurus: regularMonthlyBillsKurus,
          dayOfMonth: 20,
          accountId: bankId,
          categoryId: 'exp_fatura',
        ),
      );
    }

    // 7. Kredi ve taksit borcu varsa ekle
    if (totalLoanDebtKurus > 0 || monthlyLoanInstallmentKurus > 0) {
      final totalD = totalLoanDebtKurus > 0 ? totalLoanDebtKurus : monthlyLoanInstallmentKurus * 12;
      await _db.upsertDebt(
        DebtModel(
          id: _uuid.v4(),
          title: 'Kredi ve Taksit Ödemesi',
          type: DebtType.personalLoan,
          totalAmountKurus: totalD,
          paidAmountKurus: 0,
          monthlyInstallmentKurus: monthlyLoanInstallmentKurus > 0 ? monthlyLoanInstallmentKurus : totalD,
          paymentDate: DateTime(now.year, now.month, 15).isBefore(now)
              ? DateTime(now.month == 12 ? now.year + 1 : now.year, now.month == 12 ? 1 : now.month + 1, 15)
              : DateTime(now.year, now.month, 15),
          dueDate: DateTime(now.year + 1, now.month, 15),
        ),
      );
    }

    // 8. Birikim Hedefi varsa ekle
    if (goalTargetKurus > 0) {
      await _db.upsertSavingsGoal(
        SavingsGoalModel(
          id: _uuid.v4(),
          title: (goalTitle != null && goalTitle.trim().isNotEmpty) ? goalTitle.trim() : 'Acil Durum Fonu',
          targetAmountKurus: goalTargetKurus,
          currentAmountKurus: 0,
          targetDate: DateTime(now.year + 1, now.month, now.day),
          createdAt: now,
        ),
      );
    }

    await reloadFromDatabase();
    await updateSettings(
      _settings.copyWith(
        salaryDay: salaryDay,
        monthlyNetSalaryKurus: monthlySalaryKurus,
        onboardingCompleted: true,
      ),
    );

    if (_settings.notificationsEnabled) {
      try {
        await NotificationService.instance.requestPermissions();
        await _scheduleUpcomingReminders();
      } catch (_) {}
    }
  }

  /// Vadesi gelen duzenli gelir ve giderleri otomatik uygular (Ayni ay icinde tek sefer!)
  Future<void> _applyDueRecurringRules() async {
    final now = DateTime.now();
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    for (final rule in _recurringRules) {
      if (rule.lastAppliedYearMonth == ym) continue;
      if (now.day >= rule.dayOfMonth) {
        final existsAcc = _accounts.any((a) => a.id == rule.accountId);
        if (!existsAcc) continue;

        final updatedRule = rule.copyWith(lastAppliedYearMonth: ym);
        await _db.upsertRecurringRule(updatedRule);

        await addTransaction(
          type: rule.isIncome ? TransactionType.income : TransactionType.expense,
          amountKurus: rule.amountKurus,
          date: DateTime(now.year, now.month, rule.dayOfMonth > 28 ? 28 : rule.dayOfMonth),
          description: '${rule.title} (Otomatik Düzenli Kayıt)',
          accountId: rule.accountId,
          categoryId: rule.categoryId,
          customIdempotencyKey: 'recurring_${rule.id}_$ym',
        );
      }
    }
    _recurringRules = await _db.getRecurringRules();
  }

  // --- HESAP YONETIMI ---
  Future<void> saveAccount(AccountModel account) async {
    await _db.upsertAccount(account);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  Future<bool> removeAccount(String accountId) async {
    final used = _transactions.any((t) => t.accountId == accountId || t.targetAccountId == accountId);
    if (used) return false; // Islem gecmisi olan hesap veri butunlugu icin silinmez
    await _db.deleteAccount(accountId);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
    return true;
  }

  // --- KATEGORI VE BUTCE YONETIMI ---
  Future<void> saveCategory(CategoryModel category) async {
    await _db.upsertCategory(category);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  // --- ISLEM YONETIMI (EKLEME, DUZENLEME, SILME - BOLUM 17 KURALLARINA TAM UYUMLU) ---
  Future<bool> addTransaction({
    required TransactionType type,
    required int amountKurus,
    required DateTime date,
    required String description,
    required String accountId,
    String? targetAccountId,
    String? categoryId,
    String? relatedDebtId,
    String? relatedGoalId,
    bool isRecurring = false,
    int? recurringDay,
    String? customIdempotencyKey,
  }) async {
    if (amountKurus <= 0) return false;

    // Cift kayit onleme anahtari (Bolum 17: Ayni islem iki defa kaydedilmemeli)
    final minuteBucket = '${date.year}${date.month}${date.day}${date.hour}${date.minute}';
    final idemKey = customIdempotencyKey ??
        '${type.name}_${accountId}_${targetAccountId ?? ""}_${amountKurus}_${description.trim()}_$minuteBucket';

    if (await _db.existsIdempotencyKey(idemKey)) {
      return false;
    }

    final tx = TransactionModel(
      id: _uuid.v4(),
      type: type,
      amountKurus: amountKurus,
      date: date,
      description: description.trim().isEmpty ? _defaultDescForType(type) : description.trim(),
      accountId: accountId,
      targetAccountId: targetAccountId,
      categoryId: categoryId,
      relatedDebtId: relatedDebtId,
      relatedGoalId: relatedGoalId,
      isRecurring: isRecurring,
      recurringDay: recurringDay,
      idempotencyKey: idemKey,
    );

    final accMap = {for (final a in _accounts) a.id: a};
    final updatedBalances = FinancialCalculator.computeUpdatedAccountBalances(
      accountMap: accMap,
      tx: tx,
      reverse: false,
    );

    await _db.insertTransaction(tx);

    for (final entry in updatedBalances.entries) {
      final existing = accMap[entry.key]!;
      await _db.upsertAccount(existing.copyWith(balanceKurus: entry.value));
    }

    // Borc odemesi ise ilgili borcun odenen tutarini guncelle
    if (relatedDebtId != null) {
      final debtIdx = _debts.indexWhere((d) => d.id == relatedDebtId);
      if (debtIdx != -1) {
        final d = _debts[debtIdx];
        final nextPayDate = DateTime(
          d.paymentDate.month == 12 ? d.paymentDate.year + 1 : d.paymentDate.year,
          d.paymentDate.month == 12 ? 1 : d.paymentDate.month + 1,
          d.paymentDate.day,
        );
        await _db.upsertDebt(
          d.copyWith(
            paidAmountKurus: d.paidAmountKurus + amountKurus,
            paymentDate: nextPayDate,
          ),
        );
      }
    }

    // Birikim hedefi aktarimi ise hedefin mevcut tutarini artir (Harcama sayilmaz!)
    if (relatedGoalId != null) {
      final gIdx = _goals.indexWhere((g) => g.id == relatedGoalId);
      if (gIdx != -1) {
        final g = _goals[gIdx];
        await _db.upsertSavingsGoal(
          g.copyWith(currentAmountKurus: g.currentAmountKurus + amountKurus),
        );
      }
    }

    // Duzenli islem olarak isaretlendiyse kural olustur
    if (isRecurring && categoryId != null && (type == TransactionType.income || type == TransactionType.expense)) {
      final ym = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      await _db.upsertRecurringRule(
        RecurringRuleModel(
          id: _uuid.v4(),
          title: tx.description,
          isIncome: type == TransactionType.income,
          amountKurus: amountKurus,
          dayOfMonth: recurringDay ?? date.day,
          accountId: accountId,
          categoryId: categoryId,
          lastAppliedYearMonth: ym,
        ),
      );
    }

    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    await _evaluateSmartSpendingAlarms(tx);
    notifyListeners();
    return true;
  }

  /// Islemi siler ve TUM ilgili hesap, borc ve birikim hedefi bakiyelerini geri alir (Bolum 17)
  Future<void> deleteTransaction(String txId) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    final tx = _transactions[idx];

    final accMap = {for (final a in _accounts) a.id: a};
    final reversedBalances = FinancialCalculator.computeUpdatedAccountBalances(
      accountMap: accMap,
      tx: tx,
      reverse: true,
    );

    for (final entry in reversedBalances.entries) {
      final existing = accMap[entry.key]!;
      await _db.upsertAccount(existing.copyWith(balanceKurus: entry.value));
    }

    if (tx.relatedDebtId != null) {
      final dIdx = _debts.indexWhere((d) => d.id == tx.relatedDebtId);
      if (dIdx != -1) {
        final d = _debts[dIdx];
        final newPaid = (d.paidAmountKurus - tx.amountKurus) < 0 ? 0 : (d.paidAmountKurus - tx.amountKurus);
        await _db.upsertDebt(d.copyWith(paidAmountKurus: newPaid));
      }
    }

    if (tx.relatedGoalId != null) {
      final gIdx = _goals.indexWhere((g) => g.id == tx.relatedGoalId);
      if (gIdx != -1) {
        final g = _goals[gIdx];
        final newCur = (g.currentAmountKurus - tx.amountKurus) < 0 ? 0 : (g.currentAmountKurus - tx.amountKurus);
        await _db.upsertSavingsGoal(g.copyWith(currentAmountKurus: newCur));
      }
    }

    await _db.deleteTransactionRecord(txId);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  /// Islemi duzenler: Once eski etkileri geri alir, sonra yeni degerleri uygular
  Future<void> editTransaction({
    required String existingTxId,
    required int newAmountKurus,
    required DateTime newDate,
    required String newDescription,
    required String newAccountId,
    String? newCategoryId,
  }) async {
    final idx = _transactions.indexWhere((t) => t.id == existingTxId);
    if (idx == -1 || newAmountKurus <= 0) return;
    final oldTx = _transactions[idx];

    await deleteTransaction(existingTxId);
    await addTransaction(
      type: oldTx.type,
      amountKurus: newAmountKurus,
      date: newDate,
      description: newDescription,
      accountId: newAccountId,
      targetAccountId: oldTx.targetAccountId,
      categoryId: newCategoryId ?? oldTx.categoryId,
      relatedDebtId: oldTx.relatedDebtId,
      relatedGoalId: oldTx.relatedGoalId,
      customIdempotencyKey: 'edited_${existingTxId}_${DateTime.now().microsecondsSinceEpoch}',
    );
  }

  // --- BORC YONETIMI ---
  Future<void> saveDebt(DebtModel debt) async {
    await _db.upsertDebt(debt);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    await _scheduleUpcomingReminders();
    notifyListeners();
  }

  Future<void> removeDebt(String id) async {
    await _db.deleteDebt(id);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  // --- BIRIKIM HEDEFLERI ---
  Future<void> saveSavingsGoal(SavingsGoalModel goal) async {
    await _db.upsertSavingsGoal(goal);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  Future<void> removeSavingsGoal(String id) async {
    await _db.deleteSavingsGoal(id);
    await reloadFromDatabase();
    await _db.triggerAutoLocalBackup(_settings.toMap());
    notifyListeners();
  }

  // --- DUZENLI GELIR/GIDER KURALLARI ---
  Future<void> removeRecurringRule(String id) async {
    await _db.deleteRecurringRule(id);
    await reloadFromDatabase();
    notifyListeners();
  }

  // --- JSON YEDEKLEME VE GERI YUKLEME ---
  Future<String> exportBackupJson() async {
    final payload = await _db.exportAllToMap(_settings.toMap());
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importBackupJson(String jsonContent) async {
    final restoredSettings = await _db.restoreFromJsonString(jsonContent);
    if (restoredSettings != null) {
      await updateSettings(UserSettingsModel.fromMap(restoredSettings));
    }
    await reloadFromDatabase();
    notifyListeners();
  }

  // --- AKILLI HARCAMA ALARMLARI (BOLUM 8) ---
  Future<void> _evaluateSmartSpendingAlarms(TransactionModel latestTx) async {
    if (!_settings.notificationsEnabled || !latestTx.countsAsExpense) return;

    try {
      final s = summary;
      final sym = _settings.currencySymbol;

      // 1. Gunluk harcama limiti asildiginda
      if (s.isDailyLimitExceeded) {
        await NotificationService.instance.showInstantAlert(
          id: 1001,
          title: 'Günlük Harcama Limiti Aşıldı!',
          body: 'Bugünkü harcamanız (${MoneyUtils.formatKurus(s.todaySpentKurus, symbol: sym)}) '
              'günlük güvenli limitinizi (${MoneyUtils.formatKurus(s.dailySpendingLimitKurus, symbol: sym)}) aştı.',
        );
      }

      // 2. Kategori butcesi doldugunda veya kritik seviyeye ulastiginda
      if (latestTx.categoryId != null) {
        final catStatus = categoryBudgets.where((b) => b.category.id == latestTx.categoryId).toList();
        if (catStatus.isNotEmpty) {
          final st = catStatus.first;
          if (st.alertStatus == BudgetAlertStatus.exceeded100) {
            await NotificationService.instance.showInstantAlert(
              id: 2000 + st.category.id.hashCode.abs() % 500,
              title: '${st.category.name} Bütçesi Doldu!',
              body: '${st.category.name} kategorisinde aylık ${MoneyUtils.formatKurus(st.limitKurus, symbol: sym)} limitinizi aştınız.',
            );
          } else if (st.alertStatus == BudgetAlertStatus.critical90) {
            await NotificationService.instance.showInstantAlert(
              id: 2600 + st.category.id.hashCode.abs() % 500,
              title: '${st.category.name} Bütçesi %90 Seviyesinde',
              body: 'Kalan kategori limitiniz: ${MoneyUtils.formatKurus(st.remainingKurus, symbol: sym)}.',
            );
          }
        }
      }

      // 3. Ay sonu butce acigi tahmin edildiginde
      final sim = simulation;
      if (sim.scenarioContinueHabitBalanceKurus < 0) {
        await NotificationService.instance.showInstantAlert(
          id: 3001,
          title: 'Ay Sonu Bütçe Açığı Uyarısı',
          body: 'Mevcut harcama hızıyla ay sonunda ${MoneyUtils.formatKurus(sim.scenarioContinueHabitBalanceKurus.abs(), symbol: sym)} açık oluşabilir.',
        );
      }
    } catch (_) {}
  }

  Future<void> _scheduleUpcomingReminders() async {
    if (!_settings.notificationsEnabled) return;
    try {
      final now = DateTime.now();
      int notifId = 4000;

      // Kredi karti son odeme tarihi hatirlaticisi (2 gun oncesi saat 10:00)
      for (final acc in _accounts.where((a) => a.type == AccountType.creditCard && a.balanceKurus > 0 && a.dueDay != null)) {
        DateTime due = DateTime(now.year, now.month, acc.dueDay!.clamp(1, 28), 10, 0);
        if (due.isBefore(now)) {
          due = DateTime(now.month == 12 ? now.year + 1 : now.year, now.month == 12 ? 1 : now.month + 1, acc.dueDay!.clamp(1, 28), 10, 0);
        }
        final remindAt = due.subtract(const Duration(days: 2));
        if (remindAt.isAfter(now)) {
          await NotificationService.instance.schedulePaymentReminder(
            id: notifId++,
            title: 'Kredi Kartı Son Ödeme Tarihi Yaklaşıyor',
            body: '${acc.name} kartınızın ${MoneyUtils.formatKurus(acc.balanceKurus, symbol: _settings.currencySymbol)} ödemesi 2 gün sonra.',
            scheduledDate: remindAt,
          );
        }
      }

      // Fatura ve kredi odemesi yaklastiginda (1 gun oncesi saat 10:00)
      for (final d in _debts.where((d) => !d.isReceivable && d.remainingAmountKurus > 0)) {
        final remindAt = DateTime(d.paymentDate.year, d.paymentDate.month, d.paymentDate.day, 10, 0)
            .subtract(const Duration(days: 1));
        if (remindAt.isAfter(now)) {
          await NotificationService.instance.schedulePaymentReminder(
            id: notifId++,
            title: 'Yaklaşan Borç / Taksit Ödemesi',
            body: '${d.title} ödemeniz yarın (${MoneyUtils.formatKurus(d.monthlyInstallmentKurus, symbol: _settings.currencySymbol)}).',
            scheduledDate: remindAt,
          );
        }
      }
    } catch (_) {}
  }

  String _defaultDescForType(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return 'Gelir Kaydı';
      case TransactionType.expense:
        return 'Harcama Kaydı';
      case TransactionType.transfer:
        return 'Hesaplar Arası Transfer';
      case TransactionType.creditCardPayment:
        return 'Kredi Kartı Borç Ödemesi';
      case TransactionType.savingsTransfer:
        return 'Birikim Hedefi Aktarımı';
      case TransactionType.debtPayment:
        return 'Kredi / Borç Taksit Ödemesi';
    }
  }
}
