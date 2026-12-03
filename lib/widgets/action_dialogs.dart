import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/money_utils.dart';

Future<void> showTransactionDialog(
  BuildContext context,
  TransactionType initialType, {
  TransactionModel? editingTx,
}) async {
  final provider = context.read<FinanceProvider>();
  if (provider.accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Önce Profil > Hesap Yönetimi bölümünden bir hesap oluşturun.')),
    );
    return;
  }

  TransactionType selectedType = editingTx?.type ?? initialType;
  final amountCtrl = TextEditingController(
    text: editingTx != null ? MoneyUtils.kurusToTl(editingTx.amountKurus).toStringAsFixed(2) : '',
  );
  final descCtrl = TextEditingController(text: editingTx?.description ?? '');
  DateTime selectedDate = editingTx?.date ?? DateTime.now();

  String selectedAccountId = editingTx?.accountId ?? provider.accounts.first.id;
  String? targetAccountId = editingTx?.targetAccountId ??
      (provider.accounts.length > 1 ? provider.accounts[1].id : provider.accounts.first.id);

  final incomeCats = provider.categories.where((c) => c.kind == CategoryKind.income).toList();
  final expenseCats = provider.categories.where((c) => c.kind == CategoryKind.expense).toList();

  String? selectedCategoryId = editingTx?.categoryId ??
      (selectedType == TransactionType.income
          ? (incomeCats.isNotEmpty ? incomeCats.first.id : null)
          : (expenseCats.isNotEmpty ? expenseCats.first.id : null));

  String? selectedDebtId = editingTx?.relatedDebtId ??
      (provider.debts.isNotEmpty ? provider.debts.first.id : null);
  String? selectedGoalId = editingTx?.relatedGoalId ??
      (provider.goals.isNotEmpty ? provider.goals.first.id : null);

  bool isRecurring = editingTx?.isRecurring ?? false;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final isTransferLike = selectedType == TransactionType.transfer ||
              selectedType == TransactionType.creditCardPayment ||
              selectedType == TransactionType.savingsTransfer;

          final activeCategories = selectedType == TransactionType.income ? incomeCats : expenseCats;
          if (selectedCategoryId == null || !activeCategories.any((c) => c.id == selectedCategoryId)) {
            selectedCategoryId = activeCategories.isNotEmpty ? activeCategories.first.id : null;
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    editingTx != null ? 'İşlemi Düzenle' : 'Yeni Finansal İşlem',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  if (editingTx == null)
                    DropdownButtonFormField<TransactionType>(
                      value: selectedType,
                      decoration: const InputDecoration(labelText: 'İşlem Türü'),
                      items: const [
                        DropdownMenuItem(value: TransactionType.income, child: Text('Gelir Ekle')),
                        DropdownMenuItem(value: TransactionType.expense, child: Text('Gider / Harcama Ekle')),
                        DropdownMenuItem(value: TransactionType.transfer, child: Text('Hesaplar Arası Transfer')),
                        DropdownMenuItem(value: TransactionType.creditCardPayment, child: Text('Kredi Kartı Borç Ödemesi')),
                        DropdownMenuItem(value: TransactionType.savingsTransfer, child: Text('Birikim Hedefine Aktarım')),
                        DropdownMenuItem(value: TransactionType.debtPayment, child: Text('Kredi / Borç Taksit Ödemesi')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedType = val);
                      },
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Tutar (${provider.settings.currencySymbol})',
                      prefixIcon: const Icon(Icons.currency_lira_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedAccountId,
                    decoration: InputDecoration(
                      labelText: isTransferLike ? 'Kaynak Hesap' : 'Hesap / Ödeme Aracı',
                    ),
                    items: provider.accounts
                        .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.typeLabel})')))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => selectedAccountId = val);
                    },
                  ),
                  if (isTransferLike && editingTx == null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: targetAccountId,
                      decoration: InputDecoration(
                        labelText: selectedType == TransactionType.creditCardPayment
                            ? 'Ödenecek Kredi Kartı'
                            : 'Hedef Hesap',
                      ),
                      items: provider.accounts
                          .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.typeLabel})')))
                          .toList(),
                      onChanged: (val) => setModalState(() => targetAccountId = val),
                    ),
                  ],
                  if (selectedType == TransactionType.income || selectedType == TransactionType.expense) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: activeCategories
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                          .toList(),
                      onChanged: (val) => setModalState(() => selectedCategoryId = val),
                    ),
                  ],
                  if (selectedType == TransactionType.savingsTransfer && provider.goals.isNotEmpty && editingTx == null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedGoalId,
                      decoration: const InputDecoration(labelText: 'İlgili Birikim Hedefi'),
                      items: provider.goals
                          .map((g) => DropdownMenuItem(value: g.id, child: Text(g.title)))
                          .toList(),
                      onChanged: (val) => setModalState(() => selectedGoalId = val),
                    ),
                  ],
                  if (selectedType == TransactionType.debtPayment && provider.debts.isNotEmpty && editingTx == null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedDebtId,
                      decoration: const InputDecoration(labelText: 'Ödenen Borç / Kredi Kaydı'),
                      items: provider.debts
                          .map((d) => DropdownMenuItem(value: d.id, child: Text('${d.title} (Kalan: ${MoneyUtils.formatKurus(d.remainingAmountKurus)})')))
                          .toList(),
                      onChanged: (val) => setModalState(() => selectedDebtId = val),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Açıklama',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_rounded, color: AppColors.accentGold),
                    title: Text('Tarih: ${DateFormat('dd.MM.yyyy').format(selectedDate)}'),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setModalState(() => selectedDate = picked);
                      },
                      child: const Text('Değiştir'),
                    ),
                  ),
                  if (editingTx == null &&
                      (selectedType == TransactionType.income || selectedType == TransactionType.expense))
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Her ay otomatik tekrarla (Düzenli İşlem)'),
                      value: isRecurring,
                      onChanged: (v) => setModalState(() => isRecurring = v),
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final kurus = MoneyUtils.parseInputToKurus(amountCtrl.text);
                      if (kurus == null || kurus <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lütfen geçerli bir tutar girin.')),
                        );
                        return;
                      }
                      if (isTransferLike && selectedAccountId == targetAccountId) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Kaynak ve hedef hesap aynı olamaz.')),
                        );
                        return;
                      }

                      if (editingTx != null) {
                        await provider.editTransaction(
                          existingTxId: editingTx.id,
                          newAmountKurus: kurus,
                          newDate: selectedDate,
                          newDescription: descCtrl.text,
                          newAccountId: selectedAccountId,
                          newCategoryId: selectedCategoryId,
                        );
                        Navigator.pop(ctx);
                      } else {
                        final ok = await provider.addTransaction(
                          type: selectedType,
                          amountKurus: kurus,
                          date: selectedDate,
                          description: descCtrl.text,
                          accountId: selectedAccountId,
                          targetAccountId: isTransferLike ? targetAccountId : null,
                          categoryId: (selectedType == TransactionType.income || selectedType == TransactionType.expense)
                              ? selectedCategoryId
                              : null,
                          relatedDebtId: selectedType == TransactionType.debtPayment ? selectedDebtId : null,
                          relatedGoalId: selectedType == TransactionType.savingsTransfer ? selectedGoalId : null,
                          isRecurring: isRecurring,
                          recurringDay: selectedDate.day,
                        );
                        Navigator.pop(ctx);
                        if (!ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Aynı işlem zaten kaydedilmiş (Çift kayıt engellendi).')),
                          );
                        }
                      }
                    },
                    child: Text(editingTx != null ? 'Değişiklikleri Kaydet' : 'Kaydet'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showAddDebtDialog(BuildContext context, {DebtModel? existing}) async {
  final provider = context.read<FinanceProvider>();
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final totalCtrl = TextEditingController(
    text: existing != null ? MoneyUtils.kurusToTl(existing.totalAmountKurus).toStringAsFixed(2) : '',
  );
  final paidCtrl = TextEditingController(
    text: existing != null ? MoneyUtils.kurusToTl(existing.paidAmountKurus).toStringAsFixed(2) : '0',
  );
  final instCtrl = TextEditingController(
    text: existing != null ? MoneyUtils.kurusToTl(existing.monthlyInstallmentKurus).toStringAsFixed(2) : '',
  );
  DebtType selectedType = existing?.type ?? DebtType.personalLoan;
  DateTime paymentDate = existing?.paymentDate ?? DateTime.now().add(const Duration(days: 7));
  DateTime dueDate = existing?.dueDate ?? DateTime.now().add(const Duration(days: 180));

  await showModalBottomSheet(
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing != null ? 'Borç Kaydını Düzenle' : 'Yeni Borç / Kredi / Alacak Ekle',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DebtType>(
                value: selectedType,
                decoration: const InputDecoration(labelText: 'Borç Türü'),
                items: DebtType.values
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            DebtModel(
                              id: '',
                              title: '',
                              type: t,
                              totalAmountKurus: 0,
                              paidAmountKurus: 0,
                              monthlyInstallmentKurus: 0,
                              paymentDate: paymentDate,
                              dueDate: dueDate,
                            ).typeLabel,
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Borç / Kredi Başlığı')),
              const SizedBox(height: 12),
              TextField(
                controller: totalCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Toplam Borç Tutarı (₺)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: paidCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Bugüne Kadar Ödenen Tutar (₺)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: instCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Aylık Taksit Tutarı (₺)'),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Sıradaki Ödeme Tarihi: ${DateFormat('dd.MM.yyyy').format(paymentDate)}'),
                trailing: TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: paymentDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (d != null) setModalState(() => paymentDate = d);
                  },
                  child: const Text('Seç'),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Son Ödeme / Vade Tarihi: ${DateFormat('dd.MM.yyyy').format(dueDate)}'),
                trailing: TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040),
                    );
                    if (d != null) setModalState(() => dueDate = d);
                  },
                  child: const Text('Seç'),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final total = MoneyUtils.parseInputToKurus(totalCtrl.text) ?? 0;
                  if (titleCtrl.text.trim().isEmpty || total <= 0) return;
                  final paid = MoneyUtils.parseInputToKurus(paidCtrl.text) ?? 0;
                  final inst = MoneyUtils.parseInputToKurus(instCtrl.text) ?? total;

                  await provider.saveDebt(
                    DebtModel(
                      id: existing?.id ?? const Uuid().v4(),
                      title: titleCtrl.text.trim(),
                      type: selectedType,
                      totalAmountKurus: total,
                      paidAmountKurus: paid,
                      monthlyInstallmentKurus: inst,
                      paymentDate: paymentDate,
                      dueDate: dueDate,
                    ),
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Borç Kaydını Kaydet'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showAddGoalDialog(BuildContext context, {SavingsGoalModel? existing}) async {
  final provider = context.read<FinanceProvider>();
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final targetCtrl = TextEditingController(
    text: existing != null ? MoneyUtils.kurusToTl(existing.targetAmountKurus).toStringAsFixed(2) : '',
  );
  final currentCtrl = TextEditingController(
    text: existing != null ? MoneyUtils.kurusToTl(existing.currentAmountKurus).toStringAsFixed(2) : '0',
  );
  DateTime targetDate = existing?.targetDate ?? DateTime.now().add(const Duration(days: 365));

  await showModalBottomSheet(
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing != null ? 'Birikim Hedefini Düzenle' : 'Yeni Birikim Hedefi Oluştur',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Hedef Adı (Örn: Araba, Acil Durum Fonu, Tatil)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Hedeflenen Tutar (₺)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: currentCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Mevcut Birikmiş Tutar (₺)'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Hedef Tarihi: ${DateFormat('dd.MM.yyyy').format(targetDate)}'),
                trailing: TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: targetDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2040),
                    );
                    if (d != null) setModalState(() => targetDate = d);
                  },
                  child: const Text('Tarih Seç'),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final target = MoneyUtils.parseInputToKurus(targetCtrl.text) ?? 0;
                  if (titleCtrl.text.trim().isEmpty || target <= 0) return;
                  final current = MoneyUtils.parseInputToKurus(currentCtrl.text) ?? 0;

                  await provider.saveSavingsGoal(
                    SavingsGoalModel(
                      id: existing?.id ?? const Uuid().v4(),
                      title: titleCtrl.text.trim(),
                      targetAmountKurus: target,
                      currentAmountKurus: current,
                      targetDate: targetDate,
                      createdAt: existing?.createdAt ?? DateTime.now(),
                    ),
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Hedefi Kaydet'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
