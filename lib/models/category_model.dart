enum CategoryKind {
  income,
  expense,
}

class CategoryModel {
  final String id;
  final String name;
  final CategoryKind kind;
  final String iconName;
  final int colorValue;
  /// Aylik harcama butce limiti (kurus). 0 ise limit tanimlanmamis demektir.
  final int monthlyBudgetLimitKurus;
  final bool isDiscretionary; // Gereksiz / istege bagli harcama analizi icin

  const CategoryModel({
    required this.id,
    required this.name,
    required this.kind,
    required this.iconName,
    required this.colorValue,
    this.monthlyBudgetLimitKurus = 0,
    this.isDiscretionary = false,
  });

  CategoryModel copyWith({
    String? id,
    String? name,
    CategoryKind? kind,
    String? iconName,
    int? colorValue,
    int? monthlyBudgetLimitKurus,
    bool? isDiscretionary,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      monthlyBudgetLimitKurus: monthlyBudgetLimitKurus ?? this.monthlyBudgetLimitKurus,
      isDiscretionary: isDiscretionary ?? this.isDiscretionary,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'kind': kind.name,
      'icon_name': iconName,
      'color_value': colorValue,
      'monthly_budget_limit_kurus': monthlyBudgetLimitKurus,
      'is_discretionary': isDiscretionary ? 1 : 0,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      kind: CategoryKind.values.firstWhere(
        (e) => e.name == map['kind'],
        orElse: () => CategoryKind.expense,
      ),
      iconName: map['icon_name'] as String? ?? 'category',
      colorValue: (map['color_value'] as num).toInt(),
      monthlyBudgetLimitKurus: (map['monthly_budget_limit_kurus'] as num?)?.toInt() ?? 0,
      isDiscretionary: (map['is_discretionary'] as int? ?? 0) == 1,
    );
  }

  static List<CategoryModel> defaultCategories() {
    return const [
      // GELIR KATEGORILERI (Bolum 4)
      CategoryModel(id: 'inc_maas', name: 'Maaş', kind: CategoryKind.income, iconName: 'payments', colorValue: 0xFF10B981),
      CategoryModel(id: 'inc_prim', name: 'Prim', kind: CategoryKind.income, iconName: 'workspace_premium', colorValue: 0xFF34D399),
      CategoryModel(id: 'inc_ek', name: 'Ek gelir', kind: CategoryKind.income, iconName: 'trending_up', colorValue: 0xFF059669),
      CategoryModel(id: 'inc_iade', name: 'İade', kind: CategoryKind.income, iconName: 'AssignmentReturn', colorValue: 0xFF6EE7B7),
      CategoryModel(id: 'inc_yatirim', name: 'Yatırım geliri', kind: CategoryKind.income, iconName: 'candlestick_chart', colorValue: 0xFFD4AF37),
      CategoryModel(id: 'inc_diger', name: 'Diğer gelirler', kind: CategoryKind.income, iconName: 'account_balance_wallet', colorValue: 0xFF2DD4BF),

      // GIDER KATEGORILERI (Bolum 5 & 6)
      CategoryModel(id: 'exp_market', name: 'Market', kind: CategoryKind.expense, iconName: 'shopping_cart', colorValue: 0xFFEF4444, monthlyBudgetLimitKurus: 1000000),
      CategoryModel(id: 'exp_fatura', name: 'Faturalar', kind: CategoryKind.expense, iconName: 'receipt_long', colorValue: 0xFFF59E0B, monthlyBudgetLimitKurus: 400000),
      CategoryModel(id: 'exp_kira', name: 'Kira', kind: CategoryKind.expense, iconName: 'home', colorValue: 0xFF8B5CF6, monthlyBudgetLimitKurus: 0),
      CategoryModel(id: 'exp_yakit', name: 'Yakıt', kind: CategoryKind.expense, iconName: 'local_gas_station', colorValue: 0xFFF97316, monthlyBudgetLimitKurus: 500000),
      CategoryModel(id: 'exp_arac', name: 'Araç giderleri', kind: CategoryKind.expense, iconName: 'directions_car', colorValue: 0xFFEC4899),
      CategoryModel(id: 'exp_yemek', name: 'Yemek', kind: CategoryKind.expense, iconName: 'restaurant', colorValue: 0xFFFB7185, monthlyBudgetLimitKurus: 300000, isDiscretionary: true),
      CategoryModel(id: 'exp_alisveris', name: 'Alışveriş', kind: CategoryKind.expense, iconName: 'shopping_bag', colorValue: 0xFFA855F7, monthlyBudgetLimitKurus: 200000, isDiscretionary: true),
      CategoryModel(id: 'exp_saglik', name: 'Sağlık', kind: CategoryKind.expense, iconName: 'medical_services', colorValue: 0xFF14B8A6),
      CategoryModel(id: 'exp_eglence', name: 'Eğlence', kind: CategoryKind.expense, iconName: 'movie', colorValue: 0xFFEAB308, isDiscretionary: true),
      CategoryModel(id: 'exp_aile', name: 'Aile giderleri', kind: CategoryKind.expense, iconName: 'family_restroom', colorValue: 0xFF3B82F6),
      CategoryModel(id: 'exp_kredi', name: 'Kredi ve taksitler', kind: CategoryKind.expense, iconName: 'credit_score', colorValue: 0xFF6366F1),
      CategoryModel(id: 'exp_diger', name: 'Diğer', kind: CategoryKind.expense, iconName: 'more_horiz', colorValue: 0xFF9CA3AF, isDiscretionary: true),
    ];
  }
}
