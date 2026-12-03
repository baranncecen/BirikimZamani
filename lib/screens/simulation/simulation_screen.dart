import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';

class SimulationScreen extends StatelessWidget {
  const SimulationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final sim = provider.simulation;
    final sym = provider.settings.currencySymbol;

    Widget scenarioTile(String title, String subtitle, int balanceKurus, Color accent) {
      final isNeg = balanceKurus < 0;
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          leading: CircleAvatar(
            backgroundColor: accent.withOpacity(0.16),
            child: Icon(isNeg ? Icons.warning_amber_rounded : Icons.trending_up_rounded, color: accent),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(subtitle),
          trailing: Text(
            MoneyUtils.formatKurus(balanceKurus, symbol: sym),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isNeg ? AppColors.expenseRed : AppColors.positiveGreen,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Ay Sonu Finansal Simülasyon')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MEVCUT AY ANALİZİ', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
                  const SizedBox(height: 12),
                  _row('Aylık Toplam Gelir', MoneyUtils.formatKurus(sim.monthlyTotalIncomeKurus, symbol: sym)),
                  _row('Şu Ana Kadar Toplam Gider', MoneyUtils.formatKurus(sim.monthlyTotalExpenseSoFarKurus, symbol: sym)),
                  _row('Günlük Ortalama Harcama', MoneyUtils.formatKurus(sim.dailyAverageExpenseKurus, symbol: sym)),
                  _row('Ay Sonuna Kalan Gün', '${sim.remainingDaysInMonth} gün'),
                  _row('Beklenen Ek Gider', MoneyUtils.formatKurus(sim.expectedAdditionalExpenseKurus, symbol: sym)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('4 Farklı Ay Sonu Senaryosu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          scenarioTile(
            '1. Mevcut Harcama Alışkanlığıyla Devam',
            'Günlük ortalama harcama hızınız hiç değişmezse ay sonu tahmini bakiyeniz',
            sim.scenarioContinueHabitBalanceKurus,
            AppColors.warningOrange,
          ),
          scenarioTile(
            '2. Harcamaları %10 Azalt',
            'Kalan günlerde harcamalarınızı %10 kısarsanız oluşacak bakiye',
            sim.scenarioReduce10PercentBalanceKurus,
            AppColors.transferBlue,
          ),
          scenarioTile(
            '3. Harcamaları %20 Azalt',
            'Tasarruf moduna geçip harcamaları %20 azaltırsanız oluşacak bakiye',
            sim.scenarioReduce20PercentBalanceKurus,
            AppColors.positiveGreen,
          ),
          scenarioTile(
            '4. Günlük Belirlenen Limitte Kal',
            'Her gün güvenli harcama limitinize sadık kalırsanız ay sonu bakiyeniz',
            sim.scenarioStayWithinDailyLimitBalanceKurus,
            AppColors.accentGold,
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: AppColors.textSecondaryDark)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
