import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../utils/money_utils.dart';
import 'financial_calculator.dart';

class AiAssistantService {
  static const String _apiKeyStorageKey = 'secure_gemini_api_key';
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<void> saveApiKey(String apiKey) async {
    if (apiKey.trim().isEmpty) {
      await _secureStorage.delete(key: _apiKeyStorageKey);
    } else {
      await _secureStorage.write(key: _apiKeyStorageKey, value: apiKey.trim());
    }
  }

  Future<String?> getApiKey() async {
    try {
      return await _secureStorage.read(key: _apiKeyStorageKey);
    } catch (_) {
      return null;
    }
  }

  /// Kullanicinin sorusunu cevaplar:
  /// 1. API anahtari ve internet varsa gercek finansal ozetle Gemini API uzerinden derin analiz uretir.
  /// 2. Internet veya API anahtari yoksa %100 yerel deterministik finans algoritmasiyla gercek verilerden yanitlar.
  Future<String> askQuestion({
    required String question,
    required FinancialSummary summary,
    required MonthEndSimulationResult simulation,
    required List<TransactionModel> transactions,
    required List<CategoryModel> categories,
    required List<DebtModel> debts,
    required List<SavingsGoalModel> goals,
    required String currencySymbol,
    required DateTime now,
  }) async {
    final localReport = generateLocalDeterministicAnswer(
      question: question,
      summary: summary,
      simulation: simulation,
      transactions: transactions,
      categories: categories,
      debts: debts,
      goals: goals,
      currencySymbol: currencySymbol,
      now: now,
    );

    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      return localReport;
    }

    try {
      final contextPrompt = '''
Sen BİRİKİM ZAMANI uygulamasının Akıllı Kişisel Finans Asistanısın.
Kullanıcının gerçek verileri aşağıdadır:
- Kullanılabilir Bakiye (Nakit + Banka): ${MoneyUtils.formatKurus(summary.totalAvailableLiquidKurus, symbol: currencySymbol)}
- Bu Ay Toplam Gelir: ${MoneyUtils.formatKurus(summary.monthlyIncomeKurus, symbol: currencySymbol)}
- Bu Ay Toplam Gider: ${MoneyUtils.formatKurus(summary.monthlyExpenseKurus, symbol: currencySymbol)}
- Toplam Borç (Kredi Kartı + Krediler): ${MoneyUtils.formatKurus(summary.totalAllDebtsKurus, symbol: currencySymbol)}
- Maaşa Kalan Gün: ${summary.daysUntilSalary} gün
- Günlük Harcama Limiti: ${MoneyUtils.formatKurus(summary.dailySpendingLimitKurus, symbol: currencySymbol)}
- Ay Sonu Tahmini Bakiye: ${MoneyUtils.formatKurus(simulation.scenarioContinueHabitBalanceKurus, symbol: currencySymbol)}
- Yerel Algoritma Ön Analizi: $localReport

Kullanıcının Sorusu: "$question"
Lütfen Türkçe, net, samimi, rakamlara sadık kalarak aksiyon alınabilir kısa bir finansal yanıt ver.
''';

      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
      );
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': contextPrompt}
                  ]
                }
              ]
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          final text = candidates[0]['content']['parts'][0]['text'] as String?;
          if (text != null && text.trim().isNotEmpty) {
            return text.trim();
          }
        }
      }
      return localReport;
    } catch (_) {
      // Baglanti yoksa yerel algoritma kesintisiz devreye girer
      return localReport;
    }
  }

  /// Cevrimdisi (Offline) modda tum zorunlu finans sorularini gercek verilerle yanitlayan motor
  static String generateLocalDeterministicAnswer({
    required String question,
    required FinancialSummary summary,
    required MonthEndSimulationResult simulation,
    required List<TransactionModel> transactions,
    required List<CategoryModel> categories,
    required List<DebtModel> debts,
    required List<SavingsGoalModel> goals,
    required String currencySymbol,
    required DateTime now,
  }) {
    final q = question.toLowerCase();
    final catMap = {for (final c in categories) c.id: c};

    // Bu ayin kategori harcamalari
    final Map<String, int> currentMonthByCat = {};
    int discretionaryTotal = 0;
    for (final tx in transactions) {
      if (tx.date.year == now.year && tx.date.month == now.month && tx.countsAsExpense) {
        final cId = tx.categoryId ?? 'exp_diger';
        currentMonthByCat[cId] = (currentMonthByCat[cId] ?? 0) + tx.amountKurus;
        if (catMap[cId]?.isDiscretionary == true) {
          discretionaryTotal += tx.amountKurus;
        }
      }
    }

    // Gecen ayin toplam harcamasi
    final prevMonthDate = DateTime(now.month == 1 ? now.year - 1 : now.year, now.month == 1 ? 12 : now.month - 1, 1);
    int prevMonthExpense = 0;
    for (final tx in transactions) {
      if (tx.date.year == prevMonthDate.year && tx.date.month == prevMonthDate.month && tx.countsAsExpense) {
        prevMonthExpense += tx.amountKurus;
      }
    }

    if (q.contains('bu ay ne kadar harcadım') || (q.contains('ne kadar') && q.contains('harcadım'))) {
      return 'Bu ay toplam ${MoneyUtils.formatKurus(summary.monthlyExpenseKurus, symbol: currencySymbol)} harcama yaptınız. '
          'Günlük ortalama harcamanız ${MoneyUtils.formatKurus(simulation.dailyAverageExpenseKurus, symbol: currencySymbol)} seviyesindedir. '
          '(Not: Hesaplar arası transferler ve kredi kartı borç ödemeleri çift sayılmaması için bu tutara dahil edilmemiştir.)';
    }

    if (q.contains('en çok param nereye') || q.contains('nereye gitmiş') || q.contains('en çok harcama')) {
      if (currentMonthByCat.isEmpty) {
        return 'Bu ay henüz kaydedilmiş bir gider işleminiz bulunmuyor.';
      }
      final sorted = currentMonthByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final topCatName = catMap[sorted.first.key]?.name ?? 'Diğer';
      final topAmt = MoneyUtils.formatKurus(sorted.first.value, symbol: currencySymbol);
      final pct = summary.monthlyExpenseKurus > 0
          ? ((sorted.first.value / summary.monthlyExpenseKurus) * 100).toStringAsFixed(1)
          : '0';
      return 'Bu ay en çok harcama yaptığınız kategori **$topCatName** oldu ($topAmt — toplam giderinizin %$pct kadarı).';
    }

    if (q.contains('maaşıma kadar') || q.contains('günlük') || q.contains('ne kadar harcayabilirim')) {
      final freeBudget = summary.totalAvailableLiquidKurus -
          summary.upcomingMandatoryPaymentsKurus -
          summary.protectedMonthlySavingsKurus;
      return 'Maaşınıza **${summary.daysUntilSalary} gün** kaldı.
'
          '• Mevcut Kullanılabilir Bakiye: ${MoneyUtils.formatKurus(summary.totalAvailableLiquidKurus, symbol: currencySymbol)}
'
          '• Yaklaşan Zorunlu Ödemeler: ${MoneyUtils.formatKurus(summary.upcomingMandatoryPaymentsKurus, symbol: currencySymbol)}
'
          '• Korunan Birikim Hedefi Payı: ${MoneyUtils.formatKurus(summary.protectedMonthlySavingsKurus, symbol: currencySymbol)}
'
          '• Maaşa Kadar Serbest Bütçeniz: ${MoneyUtils.formatKurus(freeBudget < 0 ? 0 : freeBudget, symbol: currencySymbol)}
'
          '• Günlük Güvenli Harcama Limitiniz: **${MoneyUtils.formatKurus(summary.dailySpendingLimitKurus, symbol: currencySymbol)}**';
    }

    if (q.contains('bütün borçlarımı') || q.contains('tüm borçlarımı') || q.contains('borçlarımı ödersem')) {
      final totalLiquidAndSavings = summary.totalAvailableLiquidKurus + summary.totalSavingsAccountKurus;
      final afterPayoff = totalLiquidAndSavings - summary.totalAllDebtsKurus;
      if (afterPayoff >= 0) {
        return 'Toplam borcunuz ${MoneyUtils.formatKurus(summary.totalAllDebtsKurus, symbol: currencySymbol)}. '
            'Tüm nakit, banka ve birikim hesaplarınızdaki varlıklarla bütün borçlarınızı bugün kapatsanız geriye net **${MoneyUtils.formatKurus(afterPayoff, symbol: currencySymbol)}** paranız kalır.';
      } else {
        return 'Toplam borcunuz ${MoneyUtils.formatKurus(summary.totalAllDebtsKurus, symbol: currencySymbol)}. '
            'Mevcut tüm likit ve birikim varlıklarınız (${MoneyUtils.formatKurus(totalLiquidAndSavings, symbol: currencySymbol)}) düşüldüğünde borçların tamamını kapatmak için **${MoneyUtils.formatKurus(afterPayoff.abs(), symbol: currencySymbol)}** daha kaynağa ihtiyacınız var.';
      }
    }

    if (q.contains('ne kadar biriktirebilirim') || q.contains('birikim')) {
      final potential = simulation.scenarioStayWithinDailyLimitBalanceKurus > 0
          ? simulation.scenarioStayWithinDailyLimitBalanceKurus
          : 0;
      return 'Günlük harcama limitiniz olan ${MoneyUtils.formatKurus(summary.dailySpendingLimitKurus, symbol: currencySymbol)} sınırında kalırsanız, '
          'korunan birikim payınız (${MoneyUtils.formatKurus(summary.protectedMonthlySavingsKurus, symbol: currencySymbol)}) dışında ay sonunda yaklaşık **${MoneyUtils.formatKurus(potential, symbol: currencySymbol)}** ek tasarruf potansiyeliniz bulunuyor.';
    }

    if (q.contains('geçen aya göre')) {
      if (prevMonthExpense == 0) {
        return 'Geçen aya ait gider kaydı bulunmadığı için karşılaştırma bazınız bu aydan itibaren oluşturuluyor. Bu ayki gideriniz: ${MoneyUtils.formatKurus(summary.monthlyExpenseKurus, symbol: currencySymbol)}.';
      }
      final diff = summary.monthlyExpenseKurus - prevMonthExpense;
      final pct = ((diff.abs() / prevMonthExpense) * 100).toStringAsFixed(1);
      if (diff > 0) {
        return 'Geçen ay toplam ${MoneyUtils.formatKurus(prevMonthExpense, symbol: currencySymbol)} harcamıştınız. Bu ay şimdiden **${MoneyUtils.formatKurus(diff, symbol: currencySymbol)} (%$pct) daha fazla** harcama yaptınız.';
      } else if (diff < 0) {
        return 'Tebrikler! Geçen ay ${MoneyUtils.formatKurus(prevMonthExpense, symbol: currencySymbol)} harcamıştınız; bu ay geçen aya göre **${MoneyUtils.formatKurus(diff.abs(), symbol: currencySymbol)} (%$pct) daha az** harcadınız.';
      } else {
        return 'Bu ayki harcamanız geçen ay ile birebir aynı seviyede (${MoneyUtils.formatKurus(prevMonthExpense, symbol: currencySymbol)}).';
      }
    }

    if (q.contains('gereksiz') || q.contains('kısabilirim')) {
      return 'İsteğe bağlı kategorilerde (Yemek, Alışveriş, Eğlence, Diğer) bu ay toplam **${MoneyUtils.formatKurus(discretionaryTotal, symbol: currencySymbol)}** harcama yaptınız. '
          'Bu kalemlerde %20 tasarruf sağlarsanız bütçenize anında **${MoneyUtils.formatKurus((discretionaryTotal * 0.20).round(), symbol: currencySymbol)}** ek alan açabilirsiniz.';
    }

    // Varsayilan / Ay sonu yonetim tavsiyesi
    return 'Ay Sonu Bütçe Yönetim Planınız:
'
        '• Kullanılabilir Bakiye: ${MoneyUtils.formatKurus(summary.totalAvailableLiquidKurus, symbol: currencySymbol)}
'
        '• Maaşa Kalan Süre: ${summary.daysUntilSalary} gün
'
        '• Önerilen Günlük Tavan: ${MoneyUtils.formatKurus(summary.dailySpendingLimitKurus, symbol: currencySymbol)}
'
        '• Mevcut hızla ay sonu tahmini: ${MoneyUtils.formatKurus(simulation.scenarioContinueHabitBalanceKurus, symbol: currencySymbol)}
'
        '• Harcamaları %20 kısarsanız ay sonu tahmini: ${MoneyUtils.formatKurus(simulation.scenarioReduce20PercentBalanceKurus, symbol: currencySymbol)}';
  }
}
