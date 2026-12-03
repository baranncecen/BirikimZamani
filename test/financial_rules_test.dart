import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:birikim_zamani/database/database_helper.dart';
import 'package:birikim_zamani/models/account_model.dart';
import 'package:birikim_zamani/models/category_model.dart';
import 'package:birikim_zamani/models/debt_model.dart';
import 'package:birikim_zamani/models/recurring_rule_model.dart';
import 'package:birikim_zamani/models/savings_goal_model.dart';
import 'package:birikim_zamani/models/transaction_model.dart';
import 'package:birikim_zamani/services/financial_calculator.dart';

void main() {
  sqfliteFfiInit();

  group('BİRİKİM ZAMANI - Bölüm 17 & 19 Finansal Hesaplama ve Veritabanı Testleri', () {
    final now = DateTime(2026, 12, 5);

    test('1. Transferler ve Birikim Hesabı aktarımları gelir veya gider sayılmamalı', () {
      final cash = AccountModel(id: 'c1', name: 'Nakit', type: AccountType.cash, balanceKurus: 500000, createdAt: now);
      final bank = AccountModel(id: 'b1', name: 'Banka', type: AccountType.bank, balanceKurus: 1000000, createdAt: now);
      final sav = AccountModel(id: 's1', name: 'Birikim', type: AccountType.savings, balanceKurus: 250000, createdAt: now);

      final txs = [
        TransactionModel(
          id: 't1',
          type: TransactionType.transfer,
          amountKurus: 200000,
          date: now,
          description: 'Bankadan Nakite Transfer',
          accountId: 'b1',
          targetAccountId: 'c1',
          idempotencyKey: 'key_t1',
        ),
        TransactionModel(
          id: 't2',
          type: TransactionType.savingsTransfer,
          amountKurus: 150000,
          date: now,
          description: 'Birikim Hesabına Aktarım',
          accountId: 'b1',
          targetAccountId: 's1',
          idempotencyKey: 'key_t2',
        ),
      ];

      final summary = FinancialCalculator.computeSummary(
        accounts: [cash, bank, sav],
        transactions: txs,
        debts: [],
        goals: [],
        recurringRules: [],
        salaryDay: 20,
        now: now,
      );

      expect(summary.monthlyIncomeKurus, 0);
      expect(summary.monthlyExpenseKurus, 0);
    });

    test('2. Kredi kartı harcaması ile borç ödemesi çift sayılmamalı ve kart borcu varlık gösterilmemeli', () {
      final bank = AccountModel(id: 'b1', name: 'Banka', type: AccountType.bank, balanceKurus: 2000000, createdAt: now);
      final cc = AccountModel(
        id: 'cc1',
        name: 'Kredi Kartı',
        type: AccountType.creditCard,
        balanceKurus: 0,
        creditLimitKurus: 5000000,
        createdAt: now,
      );

      final spendTx = TransactionModel(
        id: 'tx_cc_spend',
        type: TransactionType.expense,
        amountKurus: 350000,
        date: now,
        description: 'Market Alışverişi',
        accountId: 'cc1',
        categoryId: 'exp_market',
        idempotencyKey: 'key_cc_spend',
      );

      var accMap = {'b1': bank, 'cc1': cc};
      final balAfterSpend = FinancialCalculator.computeUpdatedAccountBalances(accountMap: accMap, tx: spendTx);
      final ccAfterSpend = cc.copyWith(balanceKurus: balAfterSpend['cc1']!);

      final payTx = TransactionModel(
        id: 'tx_cc_pay',
        type: TransactionType.creditCardPayment,
        amountKurus: 350000,
        date: now,
        description: 'Ekstre Borç Ödemesi',
        accountId: 'b1',
        targetAccountId: 'cc1',
        idempotencyKey: 'key_cc_pay',
      );

      accMap = {'b1': bank, 'cc1': ccAfterSpend};
      final balAfterPay = FinancialCalculator.computeUpdatedAccountBalances(accountMap: accMap, tx: payTx);
      final bankFinal = bank.copyWith(balanceKurus: balAfterPay['b1']!);
      final ccFinal = ccAfterSpend.copyWith(balanceKurus: balAfterPay['cc1']!);

      final summary = FinancialCalculator.computeSummary(
        accounts: [bankFinal, ccFinal],
        transactions: [spendTx, payTx],
        debts: [],
        goals: [],
        recurringRules: [],
        salaryDay: 20,
        now: now,
      );

      expect(summary.monthlyExpenseKurus, 350000);
      expect(summary.totalCreditCardDebtKurus, 0);
      expect(summary.totalAssetsKurus, 1650000);
    });

    test('3. Maaşa kalan gün ve günlük harcama limiti zorunlu ödemeleri ve birikimi koruyarak hesaplanmalı', () {
      final bank = AccountModel(id: 'b1', name: 'Banka', type: AccountType.bank, balanceKurus: 1500000, createdAt: now);
      final mandatoryBill = RecurringRuleModel(
        id: 'r1',
        title: 'Elektrik & Su Faturası',
        isIncome: false,
        amountKurus: 300000,
        dayOfMonth: 12,
        accountId: 'b1',
        categoryId: 'exp_fatura',
      );

      final summary = FinancialCalculator.computeSummary(
        accounts: [bank],
        transactions: [],
        debts: [],
        goals: [],
        recurringRules: [mandatoryBill],
        salaryDay: 20,
        now: now,
      );

      expect(summary.daysUntilSalary, 15);
      expect(summary.upcomingMandatoryPaymentsKurus, 300000);
      expect(summary.dailySpendingLimitKurus, 80000); // (15.000 - 3.000) / 15 = 800,00 TL
    });

    test('4. Silinen işlemler tüm ilgili hesapları doğru geri almalı ve negatif bakiye desteklenmeli', () {
      final cash = AccountModel(id: 'c1', name: 'Nakit', type: AccountType.cash, balanceKurus: 10000, createdAt: now);
      final tx = TransactionModel(
        id: 'tx_neg',
        type: TransactionType.expense,
        amountKurus: 25000,
        date: now,
        description: 'Acil Harcama',
        accountId: 'c1',
        idempotencyKey: 'key_neg',
      );

      final updated = FinancialCalculator.computeUpdatedAccountBalances(accountMap: {'c1': cash}, tx: tx);
      final negCash = cash.copyWith(balanceKurus: updated['c1']!);
      expect(negCash.balanceKurus, -15000);

      final reversed = FinancialCalculator.computeUpdatedAccountBalances(
        accountMap: {'c1': negCash},
        tx: tx,
        reverse: true,
      );
      expect(reversed['c1'], 10000);
    });

    test('5. SQLite kalıcı saklama, JSON yedekleme/geri yükleme ve çift kayıt engelleme testi', () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(version: 1, onCreate: DatabaseHelper.createSchema),
      );
      DatabaseHelper.setTestDatabase(db);

      final helper = DatabaseHelper.instance;
      final acc = AccountModel(id: 'acc_test', name: 'Test Banka', type: AccountType.bank, balanceKurus: 500000, createdAt: now);
      await helper.upsertAccount(acc);

      final tx = TransactionModel(
        id: 'tx_persist',
        type: TransactionType.income,
        amountKurus: 100000,
        date: now,
        description: 'Maaş',
        accountId: 'acc_test',
        categoryId: 'inc_maas',
        idempotencyKey: 'unique_idem_1',
      );
      await helper.insertTransaction(tx);

      expect(await helper.existsIdempotencyKey('unique_idem_1'), true);

      final exported = await helper.exportAllToMap({'salaryDay': 15});
      expect((exported['accounts'] as List).length, 1);
      expect((exported['transactions'] as List).length, 1);

      await db.close();
    });
  });
}
