import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/transaction_model.dart';
import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';
import '../../widgets/action_dialogs.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final sym = provider.settings.currencySymbol;
    final now = DateTime.now();
    final dateFmt = DateFormat('dd.MM.yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Birikim Hedeflerim'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showAddGoalDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (provider.goals.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Henüz birikim hedefi oluşturmadınız. Araba, Acil Durum Fonu veya Tatil hedefi eklemek için + butonuna dokunun.'),
              ),
            ),
          ...provider.goals.map((g) {
            final pct = g.completionPercentage;
            final monthlyReq = g.requiredMonthlySavingKurus(now);
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(g.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                        Text('%${pct.toStringAsFixed(1)}',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.positiveGreen)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: (pct / 100.0).clamp(0.0, 1.0),
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(8),
                      color: AppColors.positiveGreen,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Mevcut: ${MoneyUtils.formatKurus(g.currentAmountKurus, symbol: sym)}',
                            style: const TextStyle(color: AppColors.positiveGreen, fontWeight: FontWeight.w700)),
                        Text('Hedef: ${MoneyUtils.formatKurus(g.targetAmountKurus, symbol: sym)}'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Kalan Tutar: ${MoneyUtils.formatKurus(g.remainingAmountKurus, symbol: sym)}'),
                    Text('Hedef Tarihi: ${dateFmt.format(g.targetDate)}'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.accentGold.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.savings_outlined, size: 18, color: AppColors.accentGold),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hedefe ulaşmak için aylık ayrılması gereken: ${MoneyUtils.formatKurus(monthlyReq, symbol: sym)}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.add_card_rounded, size: 18),
                          label: const Text('Para Aktar'),
                          onPressed: () => showTransactionDialog(context, TransactionType.savingsTransfer),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => showAddGoalDialog(context, existing: g),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.expenseRed),
                          onPressed: () => provider.removeSavingsGoal(g.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
