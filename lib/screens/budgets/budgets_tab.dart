import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category_model.dart';
import '../../providers/finance_provider.dart';
import '../../services/financial_calculator.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';

class BudgetsTab extends StatelessWidget {
  const BudgetsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final budgets = provider.categoryBudgets;
    final sym = provider.settings.currencySymbol;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        const Text('Akıllı Kategori Bütçeleri', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text(
          'Limit atamak veya güncellemek istediğiniz kategoriye dokunun.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondaryDark),
        ),
        const SizedBox(height: 16),
        ...budgets.map((b) {
          final info = _statusMeta(b.alertStatus);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _editCategoryLimitDialog(context, b.category),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(b.category.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        if (b.limitKurus > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: info.color.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${info.label} (%${(b.ratio * 100).toStringAsFixed(0)})',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: info.color),
                            ),
                          )
                        else
                          const Text('Limit Atanmadı (Dokun)',
                              style: TextStyle(fontSize: 12, color: AppColors.accentGold)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: b.limitKurus > 0 ? b.ratio.clamp(0.0, 1.0) : 0.0,
                      minHeight: 9,
                      borderRadius: BorderRadius.circular(6),
                      color: info.color,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Harcanan: ${MoneyUtils.formatKurus(b.spentKurus, symbol: sym)}'),
                        if (b.limitKurus > 0)
                          Text(
                            b.remainingKurus >= 0
                                ? 'Kalan İzin: ${MoneyUtils.formatKurus(b.remainingKurus, symbol: sym)}'
                                : 'Aşım: ${MoneyUtils.formatKurus(b.remainingKurus.abs(), symbol: sym)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: b.remainingKurus >= 0 ? AppColors.positiveGreen : AppColors.expenseRed,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  _AlertMeta _statusMeta(BudgetAlertStatus s) {
    switch (s) {
      case BudgetAlertStatus.normal:
        return const _AlertMeta('Güvenli', AppColors.positiveGreen);
      case BudgetAlertStatus.info50:
        return const _AlertMeta('%50 Bilgilendirme', AppColors.transferBlue);
      case BudgetAlertStatus.warning75:
        return const _AlertMeta('%75 Uyarı', AppColors.warningOrange);
      case BudgetAlertStatus.critical90:
        return const _AlertMeta('%90 Ciddi Uyarı', AppColors.severeOrange);
      case BudgetAlertStatus.exceeded100:
        return const _AlertMeta('%100 Bütçe Aşıldı', AppColors.expenseRed);
    }
  }

  void _editCategoryLimitDialog(BuildContext context, CategoryModel cat) {
    final provider = context.read<FinanceProvider>();
    final ctrl = TextEditingController(
      text: cat.monthlyBudgetLimitKurus > 0 ? MoneyUtils.kurusToTl(cat.monthlyBudgetLimitKurus).toStringAsFixed(0) : '',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${cat.name} Aylık Bütçe Limiti'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Aylık Limit Tutarı (₺)',
            helperText: 'Limiti kaldırmak için 0 girin.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              final kurus = MoneyUtils.parseInputToKurus(ctrl.text) ?? 0;
              await provider.saveCategory(cat.copyWith(monthlyBudgetLimitKurus: kurus));
              Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}

class _AlertMeta {
  final String label;
  final Color color;
  const _AlertMeta(this.label, this.color);
}
