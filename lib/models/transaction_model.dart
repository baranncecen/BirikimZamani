enum TransactionType {
  income,           // Gelir
  expense,          // Gider (Nakit, Banka veya Kredi Karti harcamasi)
  transfer,         // Hesaplar arasi transfer (Gelir/Gider SAYILMAZ)
  creditCardPayment,// Kredi karti borc odemesi (Cift gider olmamasi icin Gider SAYILMAZ, Banka->Kart transferidir)
  savingsTransfer,  // Birikim hesabina/hedefine para aktarma (Harcama SAYILMAZ)
  debtPayment,      // Kredi/Elden borc taksit odemesi (Hesaptan duser ve borcu azaltir)
}

class TransactionModel {
  final String id;
  final TransactionType type;
  final int amountKurus;
  final DateTime date;
  final String description;
  final String accountId;
  final String? targetAccountId; // Transfer, Kredi Karti Odemesi veya Birikim Aktarimi icin hedef hesap
  final String? categoryId;
  final String? relatedDebtId;
  final String? relatedGoalId;
  final bool isRecurring;
  final int? recurringDay;
  /// Cift kayit engelleme anahtari (idempotency hash)
  final String idempotencyKey;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amountKurus,
    required this.date,
    required this.description,
    required this.accountId,
    this.targetAccountId,
    this.categoryId,
    this.relatedDebtId,
    this.relatedGoalId,
    this.isRecurring = false,
    this.recurringDay,
    required this.idempotencyKey,
  });

  bool get countsAsIncome => type == TransactionType.income;

  /// Finansal Hesaplama Kurali (Bolum 17):
  /// - Transferler gider sayilmaz.
  /// - Kredi karti borc odemesi cift sayilmamasi icin gider sayilmaz (harcama yapildigi an expense olarak zaten sayilmistir).
  /// - Birikim hesabina aktarilan para harcama sayilmaz.
  /// - Kredi/taksit borc odemesi (debtPayment) kredi karti disindaki dis borclarin odenmesi oldugunda gider sayilir.
  bool get countsAsExpense =>
      type == TransactionType.expense || type == TransactionType.debtPayment;

  String get typeLabel {
    switch (type) {
      case TransactionType.income:
        return 'Gelir';
      case TransactionType.expense:
        return 'Gider';
      case TransactionType.transfer:
        return 'Transfer';
      case TransactionType.creditCardPayment:
        return 'Kredi Kartı Borç Ödemesi';
      case TransactionType.savingsTransfer:
        return 'Birikim Aktarımı';
      case TransactionType.debtPayment:
        return 'Borç / Kredi Ödemesi';
    }
  }

  TransactionModel copyWith({
    String? id,
    TransactionType? type,
    int? amountKurus,
    DateTime? date,
    String? description,
    String? accountId,
    String? targetAccountId,
    String? categoryId,
    String? relatedDebtId,
    String? relatedGoalId,
    bool? isRecurring,
    int? recurringDay,
    String? idempotencyKey,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amountKurus: amountKurus ?? this.amountKurus,
      date: date ?? this.date,
      description: description ?? this.description,
      accountId: accountId ?? this.accountId,
      targetAccountId: targetAccountId ?? this.targetAccountId,
      categoryId: categoryId ?? this.categoryId,
      relatedDebtId: relatedDebtId ?? this.relatedDebtId,
      relatedGoalId: relatedGoalId ?? this.relatedGoalId,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringDay: recurringDay ?? this.recurringDay,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'amount_kurus': amountKurus,
      'date': date.toIso8601String(),
      'description': description,
      'account_id': accountId,
      'target_account_id': targetAccountId,
      'category_id': categoryId,
      'related_debt_id': relatedDebtId,
      'related_goal_id': relatedGoalId,
      'is_recurring': isRecurring ? 1 : 0,
      'recurring_day': recurringDay,
      'idempotency_key': idempotencyKey,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TransactionType.expense,
      ),
      amountKurus: (map['amount_kurus'] as num).toInt(),
      date: DateTime.parse(map['date'] as String),
      description: map['description'] as String? ?? '',
      accountId: map['account_id'] as String,
      targetAccountId: map['target_account_id'] as String?,
      categoryId: map['category_id'] as String?,
      relatedDebtId: map['related_debt_id'] as String?,
      relatedGoalId: map['related_goal_id'] as String?,
      isRecurring: (map['is_recurring'] as int? ?? 0) == 1,
      recurringDay: map['recurring_day'] as int?,
      idempotencyKey: map['idempotency_key'] as String? ?? map['id'] as String,
    );
  }
}
