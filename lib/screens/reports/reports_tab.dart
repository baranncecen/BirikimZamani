import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/finance_provider.dart';
import '../../services/export_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  String _period = 'monthly'; // daily, weekly, monthly, yearly

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final sym = provider.settings.currencySymbol;
    final now = DateTime.now();

    final periodTxs = provider.transactions.where((tx) {
      final diffDays = now.difference(tx.date).inDays;
      switch (_period) {
        case 'daily':
          return tx.date.year == now.year && tx.date.month == now.month && tx.date.day == now.day;
        case 'weekly':
          return diffDays >= 0 && diffDays <= 7;
        case 'yearly':
          return tx.date.year == now.year;
        case 'monthly':
        default:
          return tx.date.year == now.year && tx.date.month == now.month;
      }
    }).toList();

    int periodIncome = 0;
    int periodExpense = 0;
    final Map<String, int> catBreakdown = {};

    for (final t in periodTxs) {
      if (t.countsAsIncome) periodIncome += t.amountKurus;
      if (t.countsAsExpense) {
        periodExpense += t.amountKurus;
        final cid = t.categoryId ?? 'exp_diger';
        catBreakdown[cid] = (catBreakdown[cid] ?? 0) + t.amountKurus;
      }
    }

    final catMap = {for (final c in provider.categories) c.id: c};

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Finansal Raporlar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Row(
              children: [
                IconButton(
                  tooltip: 'PDF Dışa Aktar',
                  icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.expenseRed),
                  onPressed: () => ExportService.exportAndSharePdf(
                    summary: provider.summary,
                    transactions: periodTxs,
                    accounts: provider.accounts,
                    categories: provider.categories,
                    currencySymbol: sym,
                  ),
                ),
                IconButton(
                  tooltip: 'Excel (.xlsx) Dışa Aktar',
                  icon: const Icon(Icons.table_view_rounded, color: AppColors.positiveGreen),
                  onPressed: () => ExportService.exportAndShareExcel(
                    summary: provider.summary,
                    transactions: periodTxs,
                    accounts: provider.accounts,
                    categories: provider.categories,
                    currencySymbol: sym,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'daily', label: Text('Günlük')),
            ButtonSegment(value: 'weekly', label: Text('Haftalık')),
            ButtonSegment(value: 'monthly', label: Text('Aylık')),
            ButtonSegment(value: 'yearly', label: Text('Yıllık')),
          ],
          selected: {_period},
          onSelectionChanged: (s) => setState(() => _period = s.first),
        ),
        const SizedBox(height: 18),

        // 1. Gelir - Gider Karsilastirma Grafigi
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gelir ve Gider Karşılaştırması', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 190,
                  child: BarChart(
                    BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) => Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(val == 0 ? 'Gelir' : 'Gider', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                      ),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barRods: [
                            BarChartRodData(
                              toY: MoneyUtils.kurusToTl(periodIncome),
                              color: AppColors.positiveGreen,
                              width: 36,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barRods: [
                            BarChartRodData(
                              toY: MoneyUtils.kurusToTl(periodExpense),
                              color: AppColors.expenseRed,
                              width: 36,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Gelir: ${MoneyUtils.formatKurus(periodIncome, symbol: sym)}',
                        style: const TextStyle(color: AppColors.positiveGreen, fontWeight: FontWeight.bold)),
                    Text('Gider: ${MoneyUtils.formatKurus(periodExpense, symbol: sym)}',
                        style: const TextStyle(color: AppColors.expenseRed, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Kategori Bazli Harcama Pasta Grafigi
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kategori Bazlı Harcama Dağılımı', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (catBreakdown.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Seçili dönemde kategori bazlı gider verisi yok.'),
                  )
                else
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 42,
                        sections: catBreakdown.entries.map((e) {
                          final cat = catMap[e.key];
                          final pct = periodExpense > 0 ? (e.value / periodExpense) * 100 : 0.0;
                          return PieChartSectionData(
                            value: e.value.toDouble(),
                            color: Color(cat?.colorValue ?? 0xFFD4AF37),
                            title: '%${pct.toStringAsFixed(0)}',
                            radius: 52,
                            titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                ...catBreakdown.entries.map((e) {
                  final cat = catMap[e.key];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Color(cat?.colorValue ?? 0xFFD4AF37),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(cat?.name ?? 'Diğer'),
                          ],
                        ),
                        Text(MoneyUtils.formatKurus(e.value, symbol: sym),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Varlik, Borc ve Birikim Gelisimi Ozeti
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Varlık, Borç ve Birikim Gelişimi', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Toplam Varlıklar (Nakit + Banka + Birikim)'),
                  trailing: Text(MoneyUtils.formatKurus(provider.summary.totalAssetsKurus, symbol: sym),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.positiveGreen)),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Toplam Borç Gelişimi'),
                  trailing: Text(MoneyUtils.formatKurus(provider.summary.totalAllDebtsKurus, symbol: sym),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.expenseRed)),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Net Finansal Değer'),
                  trailing: Text(MoneyUtils.formatKurus(provider.summary.netWorthKurus, symbol: sym),
                      style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.accentGold)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
