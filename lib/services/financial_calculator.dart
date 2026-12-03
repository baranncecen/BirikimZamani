import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';

enum BudgetAlertStatus {
  normal,       // < %50
  info50,       // %50 - %74.9 (Bilgilendirme)
  warning75,    // %75 - %89.9 (Uyari)
  critical90,   // %90 - %99.9 (Ciddi Uyari)
  exceeded100,  // >= %100 (Butce Asildi)
}

class CategoryBudgetStatus {
  final CategoryModel category;
  final int spentKurus;
  final int limitKurus;
  final int remainingKurus;
  final double ratio;
  final BudgetAlertStatus alertStatus;

  const CategoryBudgetStatus({
    required this.category,
    required this.spentKurus,
    required this.limitKurus,
    required this.remainingKurus,
    required this.ratio,
    required this.alertStatus,
  });
}

class MonthEndSimulationResult {
  final int dailyAverageExpenseKurus;
  final int monthlyTotalIncomeKurus;
  final int monthlyTotalExpenseSoFarKurus;
  final int remainingDaysInMonth;
  final int expectedAdditionalExpenseKurus;
  final int currentLiquidBalanceKurus;

  // 4 Farkli Senaryo Tahmini Bakiye (Bolum 9)
  final int scenarioContinueHabitBalanceKurus;
  final int scenarioReduce10PercentBalanceKurus;
  final int scenarioReduce20PercentBalanceKurus;
  final int scenarioStayWithinDailyLimitBalanceKurus;

  const MonthEndSimulationResult({
    required this.dailyAverageExpenseKurus,
    required this.monthlyTotalIncomeKurus,
    required this.monthlyTotalExpenseSoFarKurus,
    required this.remainingDaysInMonth,
    required this.expectedAdditionalExpenseKurus,
    required this.currentLiquidBalanceKurus,
    required this.scenarioContinueHabitBalanceKurus,
    required this.scenarioReduce10PercentBalanceKurus,
    required this.scenarioReduce20PercentBalanceKurus,
    required this.scenarioStayWithinDailyLimitBalanceKurus,
  });
}

class FinancialSummary {
  final int totalCashKurus;
  final int totalBankKurus;
  final int totalSavingsAccountKurus;
  final int totalAvailableLiquidKurus; // Nakit + Banka (Harcamaya hazir kullanilabilir bakiye)
  final int totalAssetsKurus;          // Nakit + Banka + Birikim + Verilen Borclar (Kredi karti borcu ASLA varlik sayilmaz!)
  final int totalCreditCardDebtKurus;
  final int totalCreditCardLimitKurus;
  final int totalAvailableCreditCardLimitKurus;
  final int totalOtherDebtsKurus;      // Kredi, taksit, elden alinan borclar
  final int totalAllDebtsKurus;        // Kredi karti borcu + Diger borclar
  final int netWorthKurus;             // Toplam Varlik - Toplam Borc
  final int monthlyIncomeKurus;
  final int monthlyExpenseKurus;
  final int daysUntilSalary;
  final int upcomingMandatoryPaymentsKurus;
  final int protectedMonthlySavingsKurus;
  final int dailySpendingLimitKurus;
  final int todaySpentKurus;
  final bool isDailyLimitExceeded;

  const FinancialSummary({
    required this.totalCashKurus,
    required this.totalBankKurus,
    required this.totalSavingsAccountKurus,
    required this.totalAvailableLiquidKurus,
    required this.totalAssetsKurus,
    required this.totalCreditCardDebtKurus,
    required this.totalCreditCardLimitKurus,
    required this.totalAvailableCreditCardLimitKurus,
    required this.totalOtherDebtsKurus,
    required this.totalAllDebtsKurus,
    required this.netWorthKurus,
    required this.monthlyIncomeKurus,
    required this.monthlyExpenseKurus,
    required this.daysUntilSalary,
    required this.upcomingMandatoryPaymentsKurus,
    required this.protectedMonthlySavingsKurus,
    required this.dailySpendingLimitKurus,
    required this.todaySpentKurus,
    required this.isDailyLimitExceeded,
  });
}

class FinancialCalculator {
  /// Maasa kalan gun sayisini hesaplar (Minimum 1 doner ki sifira bolunme olmasin)
  static int calculateDaysUntilSalary(DateTime now, int salaryDay) {
    final today = DateTime(now.year, now.month, now.day);
    int clampedThisMonth = _clampDayToMonth(now.year, now.month, salaryDay);
    DateTime nextSalary = DateTime(now.year, now.month, clampedThisMonth);

    if (!nextSalary.isAfter(today)) {
      final nextMonthYear = now.month == 12 ? now.year + 1 : now.year;
      final nextMonth = now.month == 12 ? 1 : now.month + 1;
      final clampedNext = _clampDayToMonth(nextMonthYear, nextMonth, salaryDay);
      nextSalary = DateTime(nextMonthYear, nextMonth, clampedNext);
    }

    final diff = nextSalary.difference(today).inDays;
    return diff <= 0 ? 1 : diff;
  }

  static int _clampDayToMonth(int year, int month, int day) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    if (day < 1) return 1;
    if (day > daysInMonth) return daysInMonth;
    return day;
  }

  /// Siradaki maas tarihini dondurur
  static DateTime getNextSalaryDate(DateTime now, int salaryDay) {
    final days = calculateDaysUntilSalary(now, salaryDay);
    return DateTime(now.year, now.month, now.day).add(Duration(days: days));
  }

  /// Tum finansal kurallara (Bolum 17) uyarak ozet tabloyu hesaplar
  static FinancialSummary computeSummary({
    required List<AccountModel> accounts,
    required List<TransactionModel> transactions,
    required List<DebtModel> debts,
    required List<SavingsGoalModel> goals,
    required List<RecurringRuleModel> recurringRules,
    required int salaryDay,
    required DateTime now,
  }) {
    int totalCash = 0;
    int totalBank = 0;
    int totalSavingsAcc = 0;
    int totalCcDebtFromAccounts = 0;
    int totalCcLimit = 0;
    int totalCcAvailable = 0;

    final Set<String> ccAccountIds = {};

    for (final acc in accounts) {
      switch (acc.type) {
        case AccountType.cash:
          totalCash += acc.balanceKurus;
          break;
        case AccountType.bank:
          totalBank += acc.balanceKurus;
          break;
        case AccountType.savings:
          totalSavingsAcc += acc.balanceKurus;
          break;
        case AccountType.creditCard:
          // KURAL 17: Kredi karti borcu toplam varlik olarak gosterilmez!
          ccAccountIds.add(acc.id);
          if (acc.balanceKurus > 0) {
            totalCcDebtFromAccounts += acc.balanceKurus;
          }
          totalCcLimit += acc.creditLimitKurus;
          totalCcAvailable += acc.availableCreditKurus;
          break;
      }
    }

    // Borc Kayitlari Analizi (Cift sayimi onleyerek)
    int standaloneCcDebt = 0;
    int otherDebts = 0;
    int receivables = 0;

    for (final d in debts) {
      if (d.remainingAmountKurus <= 0) continue;
      if (d.isReceivable) {
        receivables += d.remainingAmountKurus;
      } else if (d.type == DebtType.creditCard) {
        // Eger bir kredi karti hesabina bagli degilse ayrica ekle
        if (d.linkedCreditCardAccountId == null || !ccAccountIds.contains(d.linkedCreditCardAccountId)) {
          standaloneCcDebt += d.remainingAmountKurus;
        }
      } else {
        otherDebts += d.remainingAmountKurus;
      }
    }

    final totalCcDebt = totalCcDebtFromAccounts + standaloneCcDebt;
    final totalAllDebts = totalCcDebt + otherDebts;

    // Kullanilabilir Likit Bakiye (Nakit + Banka; negatif bakiye varsa dogru sekilde dusulur)
    final totalAvailableLiquid = totalCash + totalBank;

    // Toplam Varliklar: Nakit + Banka + Birikim Hesaplari + Alacaklar (Kredi karti limiti veya borcu dahil DEGILDIR)
    final totalAssets = totalCash + totalBank + totalSavingsAcc + receivables;
    final netWorth = totalAssets - totalAllDebts;

    // Bu Ayin Gelir ve Gider Toplami (Transfer, Kredi Karti Borc Odemesi ve Birikim Aktarimi HARIC!)
    int monthlyIncome = 0;
    int monthlyExpense = 0;
    int todaySpent = 0;

    for (final tx in transactions) {
      final isCurrentMonth = tx.date.year == now.year && tx.date.month == now.month;
      if (isCurrentMonth) {
        if (tx.countsAsIncome) {
          monthlyIncome += tx.amountKurus;
        } else if (tx.countsAsExpense) {
          monthlyExpense += tx.amountKurus;
        }
      }

      final isToday = tx.date.year == now.year && tx.date.month == now.month && tx.date.day == now.day;
      if (isToday && tx.countsAsExpense) {
        todaySpent += tx.amountKurus;
      }
    }

    final daysUntilSalary = calculateDaysUntilSalary(now, salaryDay);
    final nextSalaryDate = getNextSalaryDate(now, salaryDay);
    final todayDate = DateTime(now.year, now.month, now.day);

    // Maasa kadar yaklasan zorunlu odemeler (Duzenli giderler + vadesi maastan once gelen borc taksitleri)
    int upcomingMandatory = 0;
    final currentYm = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    for (final rule in recurringRules) {
      if (!rule.isIncome && rule.lastAppliedYearMonth != currentYm) {
        final clampedDay = _clampDayToMonth(now.year, now.month, rule.dayOfMonth);
        final ruleDate = DateTime(now.year, now.month, clampedDay);
        if (!ruleDate.isBefore(todayDate) && ruleDate.isBefore(nextSalaryDate)) {
          upcomingMandatory += rule.amountKurus;
        }
      }
    }

    for (final d in debts) {
      if (!d.isReceivable && d.remainingAmountKurus > 0) {
        final payDay = DateTime(d.paymentDate.year, d.paymentDate.month, d.paymentDate.day);
        if (!payDay.isBefore(todayDate) && payDay.isBefore(nextSalaryDate)) {
          final installment = d.monthlyInstallmentKurus > 0
              ? (d.monthlyInstallmentKurus > d.remainingAmountKurus ? d.remainingAmountKurus : d.monthlyInstallmentKurus)
              : d.remainingAmountKurus;
          upcomingMandatory += installment;
        }
      }
    }

    // Birikim hedefi icin bu ay ayrilmasi / korunmasi gereken tutar (Bolum 7)
    int protectedSavings = 0;
    int savedThisMonth = 0;
    for (final tx in transactions) {
      if (tx.date.year == now.year && tx.date.month == now.month && tx.type == TransactionType.savingsTransfer) {
        savedThisMonth += tx.amountKurus;
      }
    }
    int totalRequiredMonthlyGoalSaving = 0;
    for (final g in goals) {
      totalRequiredMonthlyGoalSaving += g.requiredMonthlySavingKurus(now);
    }
    if (totalRequiredMonthlyGoalSaving > savedThisMonth) {
      protectedSavings = totalRequiredMonthlyGoalSaving - savedThisMonth;
    }

    // Serbest Butce = Kullanilabilir Para - Yaklasan Zorunlu Odemeler - Korunan Birikim Payi
    final freeBudgetKurus = totalAvailableLiquid - upcomingMandatory - protectedSavings;
    final dailyLimitKurus = freeBudgetKurus <= 0 ? 0 : (freeBudgetKurus / daysUntilSalary).floor();

    return FinancialSummary(
      totalCashKurus: totalCash,
      totalBankKurus: totalBank,
      totalSavingsAccountKurus: totalSavingsAcc,
      totalAvailableLiquidKurus: totalAvailableLiquid,
      totalAssetsKurus: totalAssets,
      totalCreditCardDebtKurus: totalCcDebt,
      totalCreditCardLimitKurus: totalCcLimit,
      totalAvailableCreditCardLimitKurus: totalCcAvailable,
      totalOtherDebtsKurus: otherDebts,
      totalAllDebtsKurus: totalAllDebts,
      netWorthKurus: netWorth,
      monthlyIncomeKurus: monthlyIncome,
      monthlyExpenseKurus: monthlyExpense,
      daysUntilSalary: daysUntilSalary,
      upcomingMandatoryPaymentsKurus: upcomingMandatory,
      protectedMonthlySavingsKurus: protectedSavings,
      dailySpendingLimitKurus: dailyLimitKurus,
      todaySpentKurus: todaySpent,
      isDailyLimitExceeded: dailyLimitKurus > 0 ? todaySpent > dailyLimitKurus : todaySpent > 0,
    );
  }

  /// Kategori bazli butce kullanim oranlarini ve uyari seviyelerini (%50, %75, %90, %100) hesaplar (Bolum 6)
  static List<CategoryBudgetStatus> computeCategoryBudgets({
    required List<CategoryModel> categories,
    required List<TransactionModel> transactions,
    required DateTime now,
  }) {
    final Map<String, int> spentByCat = {};
    for (final tx in transactions) {
      if (tx.date.year == now.year && tx.date.month == now.month && tx.countsAsExpense && tx.categoryId != null) {
        spentByCat[tx.categoryId!] = (spentByCat[tx.categoryId!] ?? 0) + tx.amountKurus;
      }
    }

    final List<CategoryBudgetStatus> results = [];
    for (final cat in categories.where((c) => c.kind == CategoryKind.expense)) {
      final spent = spentByCat[cat.id] ?? 0;
      final limit = cat.monthlyBudgetLimitKurus;
      final remaining = limit > 0 ? (limit - spent) : 0;
      final ratio = limit > 0 ? (spent / limit) : 0.0;

      BudgetAlertStatus status = BudgetAlertStatus.normal;
      if (limit > 0) {
        if (ratio >= 1.0) {
          status = BudgetAlertStatus.exceeded100;
        } else if (ratio >= 0.90) {
          status = BudgetAlertStatus.critical90;
        } else if (ratio >= 0.75) {
          status = BudgetAlertStatus.warning75;
        } else if (ratio >= 0.50) {
          status = BudgetAlertStatus.info50;
        }
      }

      results.add(
        CategoryBudgetStatus(
          category: cat,
          spentKurus: spent,
          limitKurus: limit,
          remainingKurus: remaining,
          ratio: ratio,
          alertStatus: status,
        ),
      );
    }

    results.sort((a, b) => b.ratio.compareTo(a.ratio));
    return results;
  }

  /// Ay Sonu Finansal Simulasyon ve 4 Farkli Senaryo Analizi (Bolum 9)
  static MonthEndSimulationResult simulateMonthEnd({
    required FinancialSummary summary,
    required DateTime now,
  }) {
    final totalDaysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final elapsedDays = now.day <= 0 ? 1 : now.day;
    final remainingDays = totalDaysInMonth - now.day;

    final dailyAvg = (summary.monthlyExpenseKurus / elapsedDays).round();
    final expectedAdditional = dailyAvg * remainingDays;

    // Senaryo 1: Mevcut harcama aliskanligiyla devam
    final scenario1 = summary.totalAvailableLiquidKurus - expectedAdditional;

    // Senaryo 2: Harcamalari %10 azalt
    final expected10Reduced = (expectedAdditional * 0.90).round();
    final scenario2 = summary.totalAvailableLiquidKurus - expected10Reduced;

    // Senaryo 3: Harcamalari %20 azalt
    final expected20Reduced = (expectedAdditional * 0.80).round();
    final scenario3 = summary.totalAvailableLiquidKurus - expected20Reduced;

    // Senaryo 4: Gunluk belirlenen limitte kal
    final expectedWithinLimit = summary.dailySpendingLimitKurus * remainingDays;
    final scenario4 = summary.totalAvailableLiquidKurus - expectedWithinLimit;

    return MonthEndSimulationResult(
      dailyAverageExpenseKurus: dailyAvg,
      monthlyTotalIncomeKurus: summary.monthlyIncomeKurus,
      monthlyTotalExpenseSoFarKurus: summary.monthlyExpenseKurus,
      remainingDaysInMonth: remainingDays,
      expectedAdditionalExpenseKurus: expectedAdditional,
      currentLiquidBalanceKurus: summary.totalAvailableLiquidKurus,
      scenarioContinueHabitBalanceKurus: scenario1,
      scenarioReduce10PercentBalanceKurus: scenario2,
      scenarioReduce20PercentBalanceKurus: scenario3,
      scenarioStayWithinDailyLimitBalanceKurus: scenario4,
    );
  }

  /// Bir islemin hesap bakiyelerine olan net etkisini atomik olarak hesaplar (Ekleme veya Silme/Geri Alma)
  /// reverse = true verildiginde silinen islemin etkisini tam tersine cevirir (Bolum 17)
  static Map<String, int> computeUpdatedAccountBalances({
    required Map<String, AccountModel> accountMap,
    required TransactionModel tx,
    bool reverse = false,
  }) {
    final int factor = reverse ? -1 : 1;
    final Map<String, int> updatedBalances = {};

    final source = accountMap[tx.accountId];
    if (source == null) return updatedBalances;

    switch (tx.type) {
      case TransactionType.income:
        if (source.type == AccountType.creditCard) {
          // Kredi kartina gelen iade borcu azaltir
          updatedBalances[source.id] = source.balanceKurus - (tx.amountKurus * factor);
        } else {
          updatedBalances[source.id] = source.balanceKurus + (tx.amountKurus * factor);
        }
        break;

      case TransactionType.expense:
      case TransactionType.debtPayment:
        if (source.type == AccountType.creditCard) {
          // Kredi karti harcamasi kartin guncel borcunu artirir
          updatedBalances[source.id] = source.balanceKurus + (tx.amountKurus * factor);
        } else {
          // Nakit veya banka harcamasi bakiyeyi azaltir (Negatif bakiye de dogru gosterilir)
          updatedBalances[source.id] = source.balanceKurus - (tx.amountKurus * factor);
        }
        break;

      case TransactionType.transfer:
      case TransactionType.savingsTransfer:
        // Kaynak hesaptan dus, hedef hesaba ekle
        if (source.type == AccountType.creditCard) {
          updatedBalances[source.id] = source.balanceKurus + (tx.amountKurus * factor);
        } else {
          updatedBalances[source.id] = source.balanceKurus - (tx.amountKurus * factor);
        }

        if (tx.targetAccountId != null && accountMap.containsKey(tx.targetAccountId)) {
          final target = accountMap[tx.targetAccountId!]!;
          final baseTargetBal = updatedBalances[target.id] ?? target.balanceKurus;
          if (target.type == AccountType.creditCard) {
            updatedBalances[target.id] = baseTargetBal - (tx.amountKurus * factor);
          } else {
            updatedBalances[target.id] = baseTargetBal + (tx.amountKurus * factor);
          }
        }
        break;

      case TransactionType.creditCardPayment:
        // Banka/Nakit hesabindan dus, Kredi Karti borcunu azalt (Cift gider OLMAZ)
        updatedBalances[source.id] = source.balanceKurus - (tx.amountKurus * factor);
        if (tx.targetAccountId != null && accountMap.containsKey(tx.targetAccountId)) {
          final ccAcc = accountMap[tx.targetAccountId!]!;
          final baseCcBal = updatedBalances[ccAcc.id] ?? ccAcc.balanceKurus;
          updatedBalances[ccAcc.id] = baseCcBal - (tx.amountKurus * factor);
        }
        break;
    }

    return updatedBalances;
  }
}
