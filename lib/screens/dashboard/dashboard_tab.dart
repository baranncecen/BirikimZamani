import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';
import '../accounts/accounts_screen.dart';
import '../assistant/assistant_screen.dart';
import '../debts/debts_screen.dart';
import '../goals/goals_screen.dart';
import '../simulation/simulation_screen.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.summary;
    final sim = provider.simulation;
    final sym = provider.settings.currencySymbol;
    final dateFmt = DateFormat('dd.MM.yyyy');

    final avgGoalProgress = provider.goals.isEmpty
        ? 0.0
        : provider.goals.fold<double>(0.0, (p, g) => p + g.completionPercentage) / provider.goals.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Ust Baslik & Akilli Asistan Kisayolu
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('BİRİKİM ZAMANI', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                Text('Paranı yönet, geleceğini planla.', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
              ],
            ),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen())),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.accentGold),
              label: const Text('Asistan'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 1. TOPLAM KULLANILABILIR BAKIYE (HERO KART)
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF152036), Color(0xFF0E1525)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.accentGold.withOpacity(0.35), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('TOPLAM KULLANILABİLİR BAKİYE',
                  style: TextStyle(fontSize: 12, letterSpacing: 1.0, color: AppColors.textSecondaryDark)),
              const SizedBox(height: 8),
              Text(
                MoneyUtils.formatKurus(s.totalAvailableLiquidKurus, symbol: sym),
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: s.totalAvailableLiquidKurus < 0 ? AppColors.expenseRed : AppColors.positiveGreen,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _miniStat('2. Toplam Nakit', MoneyUtils.formatKurus(s.totalCashKurus, symbol: sym), Colors.white),
                  ),
                  Expanded(
                    child: _miniStat('3. Banka Toplamı', MoneyUtils.formatKurus(s.totalBankKurus, symbol: sym), Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 7 & 8. MAASA KALAN GUN VE GUNLUK GUVENLI HARCAMA LIMITI KARTI
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text('${s.daysUntilSalary}',
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.accentGold)),
                      const Text('GÜN KALDI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Günlük Harcama Limitiniz',
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondaryDark)),
                      const SizedBox(height: 4),
                      Text(
                        MoneyUtils.formatKurus(s.dailySpendingLimitKurus, symbol: sym),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: s.isDailyLimitExceeded ? AppColors.expenseRed : AppColors.positiveGreen,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bugün Harcanan: ${MoneyUtils.formatKurus(s.todaySpentKurus, symbol: sym)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: s.isDailyLimitExceeded ? AppColors.warningOrange : AppColors.textSecondaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4, 5, 6, 9 IZGARASI (Kredi Karti Borcu, Aylik Gelir, Aylik Gider, Ay Sonu Tahmini)
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            _gridMetricCard(
              title: 'Aylık Gelir',
              value: MoneyUtils.formatKurus(s.monthlyIncomeKurus, symbol: sym),
              color: AppColors.positiveGreen,
              icon: Icons.arrow_downward_rounded,
            ),
            _gridMetricCard(
              title: 'Aylık Gider',
              value: MoneyUtils.formatKurus(s.monthlyExpenseKurus, symbol: sym),
              color: AppColors.expenseRed,
              icon: Icons.arrow_upward_rounded,
            ),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DebtsScreen())),
              child: _gridMetricCard(
                title: 'Kredi Kartı Borcu',
                value: MoneyUtils.formatKurus(s.totalCreditCardDebtKurus, symbol: sym),
                color: AppColors.warningOrange,
                icon: Icons.credit_card_rounded,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SimulationScreen())),
              child: _gridMetricCard(
                title: 'Ay Sonu Tahmini',
                value: MoneyUtils.formatKurus(sim.scenarioContinueHabitBalanceKurus, symbol: sym),
                color: sim.scenarioContinueHabitBalanceKurus < 0 ? AppColors.expenseRed : AppColors.accentGold,
                icon: Icons.insights_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Hizli Modul Gecisleri (Hesaplarim, Borclar, Hedefler, Simulasyon)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _quickNavChip(context, Icons.account_balance_wallet_outlined, 'Hesaplar', const AccountsScreen()),
            _quickNavChip(context, Icons.credit_score_outlined, 'Borçlar', const DebtsScreen()),
            _quickNavChip(context, Icons.flag_outlined, 'Hedefler', const GoalsScreen()),
            _quickNavChip(context, Icons.query_stats_rounded, 'Simülasyon', const SimulationScreen()),
          ],
        ),
        const SizedBox(height: 16),

        // 10. BIRIKIM HEDEFI ILERLEMESI
        Card(
          child: ListTile(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen())),
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            leading: const CircleAvatar(
              backgroundColor: Color(0x2210B981),
              child: Icon(Icons.savings_rounded, color: AppColors.positiveGreen),
            ),
            title: const Text('Birikim Hedefleri İlerlemesi', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                value: (avgGoalProgress / 100.0).clamp(0.0, 1.0),
                minHeight: 8,
                borderRadius: BorderRadius.circular(6),
                color: AppColors.positiveGreen,
              ),
            ),
            trailing: Text('%${avgGoalProgress.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.positiveGreen)),
          ),
        ),
        const SizedBox(height: 16),

        // 11. YAKLASAN ODEMELER LISTESI
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Yaklaşan Zorunlu Ödemeler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
              MoneyUtils.formatKurus(s.upcomingMandatoryPaymentsKurus, symbol: sym),
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.warningOrange),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (provider.debts.where((d) => d.remainingAmountKurus > 0 && !d.isReceivable).isEmpty &&
            provider.recurringRules.where((r) => !r.isIncome).isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Maaş gününüze kadar bekleyen zorunlu fatura veya taksit ödemesi görünmüyor.'),
            ),
          ),
        ...provider.debts.where((d) => d.remainingAmountKurus > 0 && !d.isReceivable).take(4).map(
              (d) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.event_note_rounded, color: AppColors.warningOrange),
                  title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Ödeme Tarihi: ${dateFmt.format(d.paymentDate)}'),
                  trailing: Text(
                    MoneyUtils.formatKurus(d.monthlyInstallmentKurus, symbol: sym),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.expenseRed),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _miniStat(String label, String val, Color c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark)),
        const SizedBox(height: 3),
        Text(val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c)),
      ],
    );
  }

  Widget _gridMetricCard({required String title, required String value, required Color color, required IconData icon}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickNavChip(BuildContext context, IconData icon, String label, Widget screen) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: AppColors.accentGold),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
