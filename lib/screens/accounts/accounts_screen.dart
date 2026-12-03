import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/account_model.dart';
import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money_utils.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final sym = provider.settings.currencySymbol;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hesaplarım'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAccountForm(context),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: provider.accounts.length,
        itemBuilder: (ctx, i) {
          final a = provider.accounts[i];
          final isCc = a.type == AccountType.creditCard;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                isCc
                    ? '${a.typeLabel} • Toplam Limit: ${MoneyUtils.formatKurus(a.creditLimitKurus, symbol: sym)}'
                    : a.typeLabel,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isCc
                        ? 'Borç: ${MoneyUtils.formatKurus(a.balanceKurus, symbol: sym)}'
                        : MoneyUtils.formatKurus(a.balanceKurus, symbol: sym),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isCc ? AppColors.expenseRed : AppColors.positiveGreen,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () async {
                      final ok = await provider.removeAccount(a.id);
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('İşlem geçmişi bulunan hesap veri bütünlüğü için silinemez.')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAccountForm(BuildContext context) {
    final provider = context.read<FinanceProvider>();
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController();
    final limitCtrl = TextEditingController();
    AccountType type = AccountType.bank;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Yeni Hesap Ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<AccountType>(
                value: type,
                decoration: const InputDecoration(labelText: 'Hesap Türü'),
                items: const [
                  DropdownMenuItem(value: AccountType.cash, child: Text('Nakit')),
                  DropdownMenuItem(value: AccountType.bank, child: Text('Banka Hesabı')),
                  DropdownMenuItem(value: AccountType.creditCard, child: Text('Kredi Kartı')),
                  DropdownMenuItem(value: AccountType.savings, child: Text('Birikim Hesabı')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => type = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Hesap Adı')),
              const SizedBox(height: 12),
              TextField(
                controller: balCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: type == AccountType.creditCard ? 'Mevcut Güncel Borç (₺)' : 'Başlangıç Bakiyesi (₺)',
                ),
              ),
              if (type == AccountType.creditCard) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Kredi Kartı Limiti (₺)'),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  await provider.saveAccount(
                    AccountModel(
                      id: const Uuid().v4(),
                      name: nameCtrl.text.trim(),
                      type: type,
                      balanceKurus: MoneyUtils.parseInputToKurus(balCtrl.text) ?? 0,
                      creditLimitKurus: MoneyUtils.parseInputToKurus(limitCtrl.text) ?? 0,
                      dueDay: type == AccountType.creditCard ? 15 : null,
                      createdAt: DateTime.now(),
                    ),
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Hesabı Oluştur'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
