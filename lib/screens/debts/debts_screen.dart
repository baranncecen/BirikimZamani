import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/transaction_model.dart';
import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';
import '../../widgets/action_dialogs.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final sym = provider.settings.currencySymbol;
    final summary = provider.summary;
    final dateFmt = DateFormat('dd.MM.yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Borç ve Kredi Kartı Yönetimi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showAddDebtDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOPLAM BORÇ YÜKÜ (KART + KREDİLER)', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
                  const SizedBox(height: 6),
                  Text(
                    MoneyUtils.formatKurus(summary.totalAllDebtsKurus, symbol: sym),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.expenseRed),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Kredi Kartı Borçları: ${MoneyUtils.formatKurus(summary.totalCreditCardDebtKurus, symbol: sym)}'),
                      Text('Kalan Kart Limiti: ${MoneyUtils.formatKurus(summary.totalAvailableCreditCardLimitKurus, symbol: sym)}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Borç Ödeme Takvimi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (provider.debts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Kayıtlı kredi veya taksit borcunuz bulunmuyor. Sağ üstten ekleyebilirsiniz.'),
              ),
            ),
          ...provider.debts.map((d) {
            final pct = d.totalAmountKurus > 0 ? (d.paidAmountKurus / d.totalAmountKurus).clamp(0.0, 1.0) : 0.0;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(d.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                        Chip(
                          label: Text(d.typeLabel, style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: pct,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(6),
                      color: d.isReceivable ? AppColors.positiveGreen : AppColors.accentGold,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Kalan: ${MoneyUtils.formatKurus(d.remainingAmountKurus, symbol: sym)}',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.expenseRed)),
                        Text('Ödenen: ${MoneyUtils.formatKurus(d.paidAmountKurus, symbol: sym)}'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Taksit: ${MoneyUtils.formatKurus(d.monthlyInstallmentKurus, symbol: sym)}'),
                        Text('Ödeme Günü: ${dateFmt.format(d.paymentDate)}'),
                      ],
                    ),
                    Text('Son Vade: ${dateFmt.format(d.dueDate)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (d.remainingAmountKurus > 0 && !d.isReceivable)
                          TextButton.icon(
                            icon: const Icon(Icons.payment_rounded, size: 18),
                            label: const Text('Taksit Öde'),
                            onPressed: () => showTransactionDialog(context, TransactionType.debtPayment),
                          ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => showAddDebtDialog(context, existing: d),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.expenseRed),
                          onPressed: () => provider.removeDebt(d.id),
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
