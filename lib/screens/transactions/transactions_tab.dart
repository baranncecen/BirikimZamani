import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/transaction_model.dart';
import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';
import '../../widgets/action_dialogs.dart';

class TransactionsTab extends StatefulWidget {
  const TransactionsTab({super.key});

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  String _filter = 'all'; // all, income, expense, transfer

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final sym = provider.settings.currencySymbol;
    final dateFmt = DateFormat('dd.MM.yyyy');
    final accMap = {for (final a in provider.accounts) a.id: a.name};
    final catMap = {for (final c in provider.categories) c.id: c.name};

    final filtered = provider.transactions.where((tx) {
      if (_filter == 'income') return tx.countsAsIncome;
      if (_filter == 'expense') return tx.countsAsExpense;
      if (_filter == 'transfer') return !tx.countsAsIncome && !tx.countsAsExpense;
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tüm Finansal İşlemler', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.accentGold),
                onPressed: () => showTransactionDialog(context, TransactionType.expense),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _chip('Tümü', 'all'),
              const SizedBox(width: 8),
              _chip('Gelirler', 'income'),
              const SizedBox(width: 8),
              _chip('Giderler', 'expense'),
              const SizedBox(width: 8),
              _chip('Transfer & Birikim', 'transfer'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Seçili filtrede henüz işlem kaydı bulunmuyor.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final tx = filtered[i];
                    final Color amtColor = tx.countsAsIncome
                        ? AppColors.positiveGreen
                        : (tx.countsAsExpense ? AppColors.expenseRed : AppColors.transferBlue);
                    final String prefix = tx.countsAsIncome ? '+' : (tx.countsAsExpense ? '-' : '⇄ ');

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: amtColor.withOpacity(0.15),
                          child: Icon(
                            tx.countsAsIncome
                                ? Icons.south_west_rounded
                                : (tx.countsAsExpense ? Icons.north_east_rounded : Icons.swap_horiz_rounded),
                            color: amtColor,
                          ),
                        ),
                        title: Text(tx.description, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${dateFmt.format(tx.date)} • ${accMap[tx.accountId] ?? "Hesap"} '
                          '${tx.categoryId != null ? "• ${catMap[tx.categoryId] ?? ""}" : "• ${tx.typeLabel}"}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (val) async {
                            if (val == 'edit') {
                              await showTransactionDialog(context, tx.type, editingTx: tx);
                            } else if (val == 'delete') {
                              await provider.deleteTransaction(tx.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                            PopupMenuItem(value: 'delete', child: Text('Sil (Bakiyeyi Geri Al)')),
                          ],
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$prefix${MoneyUtils.formatKurus(tx.amountKurus, symbol: sym)}',
                                style: TextStyle(fontWeight: FontWeight.w800, color: amtColor),
                              ),
                              const Icon(Icons.more_vert_rounded, size: 18),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _chip(String label, String key) {
    final selected = _filter == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = key),
    );
  }
}
