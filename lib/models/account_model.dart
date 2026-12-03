enum AccountType {
  cash,       // Nakit
  bank,       // Banka Hesabi
  creditCard, // Kredi Karti (balanceKurus borcu temsil eder, orn: 500000 = 5.000 TL borc)
  savings,    // Birikim Hesabi
}

class AccountModel {
  final String id;
  final String name;
  final AccountType type;
  /// Nakit, Banka ve Birikim icin mevcut bakiye (kurus).
  /// Kredi Karti icin mevcut guncel borc (kurus, pozitif deger borc anlamina gelir).
  final int balanceKurus;
  /// Sadece Kredi Karti icin toplam kart limiti (kurus). Diger hesaplarda 0.
  final int creditLimitKurus;
  /// Kredi karti hesap kesim veya son odeme gunu (1-31 arasi, opsiyonel)
  final int? dueDay;
  final DateTime createdAt;

  const AccountModel({
    required this.id,
    required this.name,
    required this.type,
    required this.balanceKurus,
    this.creditLimitKurus = 0,
    this.dueDay,
    required this.createdAt,
  });

  int get availableCreditKurus {
    if (type != AccountType.creditCard) return 0;
    final rem = creditLimitKurus - balanceKurus;
    return rem < 0 ? 0 : rem;
  }

  String get typeLabel {
    switch (type) {
      case AccountType.cash:
        return 'Nakit';
      case AccountType.bank:
        return 'Banka Hesabı';
      case AccountType.creditCard:
        return 'Kredi Kartı';
      case AccountType.savings:
        return 'Birikim Hesabı';
    }
  }

  AccountModel copyWith({
    String? id,
    String? name,
    AccountType? type,
    int? balanceKurus,
    int? creditLimitKurus,
    int? dueDay,
    DateTime? createdAt,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balanceKurus: balanceKurus ?? this.balanceKurus,
      creditLimitKurus: creditLimitKurus ?? this.creditLimitKurus,
      dueDay: dueDay ?? this.dueDay,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'balance_kurus': balanceKurus,
      'credit_limit_kurus': creditLimitKurus,
      'due_day': dueDay,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      id: map['id'] as String,
      name: map['name'] as String,
      type: AccountType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => AccountType.cash,
      ),
      balanceKurus: (map['balance_kurus'] as num).toInt(),
      creditLimitKurus: (map['credit_limit_kurus'] as num?)?.toInt() ?? 0,
      dueDay: map['due_day'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
