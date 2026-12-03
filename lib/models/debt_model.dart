enum DebtType {
  creditCard,        // Kredi karti borclari
  personalLoan,      // Ihtiyac kredileri
  vehicleLoan,       // Arac kredileri
  borrowedCash,      // Elden alinan borclar
  lentCash,          // Verilen borclar (Alacak)
  installmentPurchase,// Taksitli alisverisler
}

class DebtModel {
  final String id;
  final String title;
  final DebtType type;
  final int totalAmountKurus;
  final int paidAmountKurus;
  final int monthlyInstallmentKurus;
  final DateTime paymentDate; // Siradaki odeme tarihi
  final DateTime dueDate;     // Son odeme / vade bitis tarihi
  final String? linkedCreditCardAccountId; // Kredi karti hesabina bagliysa cift sayimi onler

  const DebtModel({
    required this.id,
    required this.title,
    required this.type,
    required this.totalAmountKurus,
    required this.paidAmountKurus,
    required this.monthlyInstallmentKurus,
    required this.paymentDate,
    required this.dueDate,
    this.linkedCreditCardAccountId,
  });

  int get remainingAmountKurus {
    final rem = totalAmountKurus - paidAmountKurus;
    return rem < 0 ? 0 : rem;
  }

  bool get isReceivable => type == DebtType.lentCash;

  String get typeLabel {
    switch (type) {
      case DebtType.creditCard:
        return 'Kredi Kartı Borcu';
      case DebtType.personalLoan:
        return 'İhtiyaç Kredisi';
      case DebtType.vehicleLoan:
        return 'Araç Kredisi';
      case DebtType.borrowedCash:
        return 'Elden Alınan Borç';
      case DebtType.lentCash:
        return 'Verilen Borç (Alacak)';
      case DebtType.installmentPurchase:
        return 'Taksitli Alışveriş';
    }
  }

  DebtModel copyWith({
    String? id,
    String? title,
    DebtType? type,
    int? totalAmountKurus,
    int? paidAmountKurus,
    int? monthlyInstallmentKurus,
    DateTime? paymentDate,
    DateTime? dueDate,
    String? linkedCreditCardAccountId,
  }) {
    return DebtModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      totalAmountKurus: totalAmountKurus ?? this.totalAmountKurus,
      paidAmountKurus: paidAmountKurus ?? this.paidAmountKurus,
      monthlyInstallmentKurus: monthlyInstallmentKurus ?? this.monthlyInstallmentKurus,
      paymentDate: paymentDate ?? this.paymentDate,
      dueDate: dueDate ?? this.dueDate,
      linkedCreditCardAccountId: linkedCreditCardAccountId ?? this.linkedCreditCardAccountId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'type': type.name,
      'total_amount_kurus': totalAmountKurus,
      'paid_amount_kurus': paidAmountKurus,
      'monthly_installment_kurus': monthlyInstallmentKurus,
      'payment_date': paymentDate.toIso8601String(),
      'due_date': dueDate.toIso8601String(),
      'linked_cc_account_id': linkedCreditCardAccountId,
    };
  }

  factory DebtModel.fromMap(Map<String, dynamic> map) {
    return DebtModel(
      id: map['id'] as String,
      title: map['title'] as String,
      type: DebtType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => DebtType.personalLoan,
      ),
      totalAmountKurus: (map['total_amount_kurus'] as num).toInt(),
      paidAmountKurus: (map['paid_amount_kurus'] as num).toInt(),
      monthlyInstallmentKurus: (map['monthly_installment_kurus'] as num).toInt(),
      paymentDate: DateTime.parse(map['payment_date'] as String),
      dueDate: DateTime.parse(map['due_date'] as String),
      linkedCreditCardAccountId: map['linked_cc_account_id'] as String?,
    );
  }
}
