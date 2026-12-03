class RecurringRuleModel {
  final String id;
  final String title;
  final bool isIncome;
  final int amountKurus;
  final int dayOfMonth; // 1 - 31
  final String accountId;
  final String categoryId;
  final String? lastAppliedYearMonth; // Orn: "2026-12" - Ayni ay iki kez uygulanmasini onler

  const RecurringRuleModel({
    required this.id,
    required this.title,
    required this.isIncome,
    required this.amountKurus,
    required this.dayOfMonth,
    required this.accountId,
    required this.categoryId,
    this.lastAppliedYearMonth,
  });

  RecurringRuleModel copyWith({
    String? id,
    String? title,
    bool? isIncome,
    int? amountKurus,
    int? dayOfMonth,
    String? accountId,
    String? categoryId,
    String? lastAppliedYearMonth,
  }) {
    return RecurringRuleModel(
      id: id ?? this.id,
      title: title ?? this.title,
      isIncome: isIncome ?? this.isIncome,
      amountKurus: amountKurus ?? this.amountKurus,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      lastAppliedYearMonth: lastAppliedYearMonth ?? this.lastAppliedYearMonth,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'is_income': isIncome ? 1 : 0,
      'amount_kurus': amountKurus,
      'day_of_month': dayOfMonth,
      'account_id': accountId,
      'category_id': categoryId,
      'last_applied_ym': lastAppliedYearMonth,
    };
  }

  factory RecurringRuleModel.fromMap(Map<String, dynamic> map) {
    return RecurringRuleModel(
      id: map['id'] as String,
      title: map['title'] as String,
      isIncome: (map['is_income'] as int? ?? 0) == 1,
      amountKurus: (map['amount_kurus'] as num).toInt(),
      dayOfMonth: (map['day_of_month'] as num).toInt(),
      accountId: map['account_id'] as String,
      categoryId: map['category_id'] as String,
      lastAppliedYearMonth: map['last_applied_ym'] as String?,
    );
  }
}

class UserSettingsModel {
  final int salaryDay; // 1 - 31
  final int monthlyNetSalaryKurus;
  final String currencySymbol;
  final bool isDarkMode;
  final bool notificationsEnabled;
  final bool onboardingCompleted;

  const UserSettingsModel({
    this.salaryDay = 1,
    this.monthlyNetSalaryKurus = 0,
    this.currencySymbol = '₺',
    this.isDarkMode = true,
    this.notificationsEnabled = true,
    this.onboardingCompleted = false,
  });

  UserSettingsModel copyWith({
    int? salaryDay,
    int? monthlyNetSalaryKurus,
    String? currencySymbol,
    bool? isDarkMode,
    bool? notificationsEnabled,
    bool? onboardingCompleted,
  }) {
    return UserSettingsModel(
      salaryDay: salaryDay ?? this.salaryDay,
      monthlyNetSalaryKurus: monthlyNetSalaryKurus ?? this.monthlyNetSalaryKurus,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'salaryDay': salaryDay,
      'monthlyNetSalaryKurus': monthlyNetSalaryKurus,
      'currencySymbol': currencySymbol,
      'isDarkMode': isDarkMode,
      'notificationsEnabled': notificationsEnabled,
      'onboardingCompleted': onboardingCompleted,
    };
  }

  factory UserSettingsModel.fromMap(Map<String, dynamic> map) {
    return UserSettingsModel(
      salaryDay: (map['salaryDay'] as num?)?.toInt() ?? 1,
      monthlyNetSalaryKurus: (map['monthlyNetSalaryKurus'] as num?)?.toInt() ?? 0,
      currencySymbol: map['currencySymbol'] as String? ?? '₺',
      isDarkMode: map['isDarkMode'] as bool? ?? true,
      notificationsEnabled: map['notificationsEnabled'] as bool? ?? true,
      onboardingCompleted: map['onboardingCompleted'] as bool? ?? false,
    );
  }
}
