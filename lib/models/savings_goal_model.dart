class SavingsGoalModel {
  final String id;
  final String title;
  final int targetAmountKurus;
  final int currentAmountKurus;
  final DateTime targetDate;
  final DateTime createdAt;

  const SavingsGoalModel({
    required this.id,
    required this.title,
    required this.targetAmountKurus,
    required this.currentAmountKurus,
    required this.targetDate,
    required this.createdAt,
  });

  int get remainingAmountKurus {
    final rem = targetAmountKurus - currentAmountKurus;
    return rem < 0 ? 0 : rem;
  }

  double get completionPercentage {
    if (targetAmountKurus <= 0) return 0;
    final pct = (currentAmountKurus / targetAmountKurus) * 100.0;
    return pct > 100.0 ? 100.0 : (pct < 0 ? 0 : pct);
  }

  /// Hedef tarihine kadar aylik ne kadar biriktirilmesi gerektigini hesaplar (kurus)
  int requiredMonthlySavingKurus(DateTime now) {
    if (remainingAmountKurus <= 0) return 0;
    final monthsDiff = (targetDate.year - now.year) * 12 + (targetDate.month - now.month);
    final effectiveMonths = monthsDiff <= 0 ? 1 : monthsDiff;
    return (remainingAmountKurus / effectiveMonths).ceil();
  }

  SavingsGoalModel copyWith({
    String? id,
    String? title,
    int? targetAmountKurus,
    int? currentAmountKurus,
    DateTime? targetDate,
    DateTime? createdAt,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmountKurus: targetAmountKurus ?? this.targetAmountKurus,
      currentAmountKurus: currentAmountKurus ?? this.currentAmountKurus,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'target_amount_kurus': targetAmountKurus,
      'current_amount_kurus': currentAmountKurus,
      'target_date': targetDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SavingsGoalModel.fromMap(Map<String, dynamic> map) {
    return SavingsGoalModel(
      id: map['id'] as String,
      title: map['title'] as String,
      targetAmountKurus: (map['target_amount_kurus'] as num).toInt(),
      currentAmountKurus: (map['current_amount_kurus'] as num).toInt(),
      targetDate: DateTime.parse(map['target_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
