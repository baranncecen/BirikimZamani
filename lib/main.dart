import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'models/transaction_model.dart';
import 'providers/finance_provider.dart';
import 'screens/budgets/budgets_tab.dart';
import 'screens/dashboard/dashboard_tab.dart';
import 'screens/profile/profile_tab.dart';
import 'screens/reports/reports_tab.dart';
import 'screens/transactions/transactions_tab.dart';
import 'theme/app_theme.dart';
import 'utils/money_utils.dart';
import 'widgets/action_dialogs.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = FinanceProvider();
  await provider.initialize();
  runApp(
    ChangeNotifierProvider.value(
      value: provider,
      child: const BirikimZamaniApp(),
    ),
  );
}

class BirikimZamaniApp extends StatelessWidget {
  const BirikimZamaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<FinanceProvider>().settings;
    return MaterialApp(
      title: 'BİRİKİM ZAMANI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashGateScreen(),
    );
  }
}

class SplashGateScreen extends StatefulWidget {
  const SplashGateScreen({super.key});

  @override
  State<SplashGateScreen> createState() => _SplashGateScreenState();
}

class _SplashGateScreenState extends State<SplashGateScreen> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return Scaffold(
        backgroundColor: AppColors.darkBg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/splash_logo.png', width: 112, height: 112),
              const SizedBox(height: 20),
              const Text(
                'BİRİKİM ZAMANI',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Paranı yönet, geleceğini planla.',
                style: TextStyle(fontSize: 15, color: AppColors.textSecondaryDark),
              ),
            ],
          ),
        ),
      );
    }

    final onboarded = context.watch<FinanceProvider>().settings.onboardingCompleted;
    return onboarded ? const MainShellScreen() : const OnboardingWizardScreen();
  }
}

class OnboardingWizardScreen extends StatefulWidget {
  const OnboardingWizardScreen({super.key});

  @override
  State<OnboardingWizardScreen> createState() => _OnboardingWizardScreenState();
}

class _OnboardingWizardScreenState extends State<OnboardingWizardScreen> {
  int _salaryDay = 1;
  final _salaryCtrl = TextEditingController();
  final _cashCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController(text: 'Ana Banka Hesabı');
  final _bankBalCtrl = TextEditingController();
  final _ccNameCtrl = TextEditingController();
  final _ccDebtCtrl = TextEditingController();
  final _ccLimitCtrl = TextEditingController();
  final _loanMonthlyCtrl = TextEditingController();
  final _loanTotalCtrl = TextEditingController();
  final _regularBillsCtrl = TextEditingController();
  final _goalTitleCtrl = TextEditingController(text: 'Acil Durum Fonu');
  final _goalTargetCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Birikim Zamanı Kurulum Sihirbazı')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Paranı yönet, geleceğini planla.
Tüm alanlar isteğe bağlıdır; dilediğiniz zaman Profil menüsünden güncelleyebilirsiniz.',
            style: TextStyle(color: AppColors.textSecondaryDark),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _salaryCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Aylık Net Maaş (₺)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: _salaryDay,
            decoration: const InputDecoration(labelText: 'Maaş Ödeme Günü'),
            items: List.generate(31, (i) => DropdownMenuItem(value: i + 1, child: Text('Her ayın ${i + 1}. günü'))),
            onChanged: (v) => setState(() => _salaryDay = v ?? 1),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cashCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Mevcut Nakit Bakiye (₺)'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _bankNameCtrl, decoration: const InputDecoration(labelText: 'Banka Hesabı Adı')),
          const SizedBox(height: 12),
          TextField(
            controller: _bankBalCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Mevcut Banka Bakiyesi (₺)'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _ccNameCtrl, decoration: const InputDecoration(labelText: 'Kredi Kartı Adı (Varsa)')),
          const SizedBox(height: 12),
          TextField(
            controller: _ccDebtCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Mevcut Kredi Kartı Borcu (₺)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ccLimitCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Kredi Kartı Toplam Limiti (₺)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _loanMonthlyCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Aylık Kredi ve Taksit Ödemeleri (₺)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _regularBillsCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Düzenli Sabit Giderler / Faturalar (₺)'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _goalTitleCtrl, decoration: const InputDecoration(labelText: 'İlk Birikim Hedefi Adı')),
          const SizedBox(height: 12),
          TextField(
            controller: _goalTargetCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Birikim Hedefi Tutarı (₺)'),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              await context.read<FinanceProvider>().completeOnboarding(
                    salaryDay: _salaryDay,
                    monthlySalaryKurus: MoneyUtils.parseInputToKurus(_salaryCtrl.text) ?? 0,
                    initialCashKurus: MoneyUtils.parseInputToKurus(_cashCtrl.text) ?? 0,
                    bankName: _bankNameCtrl.text,
                    initialBankKurus: MoneyUtils.parseInputToKurus(_bankBalCtrl.text) ?? 0,
                    creditCardName: _ccNameCtrl.text,
                    initialCcDebtKurus: MoneyUtils.parseInputToKurus(_ccDebtCtrl.text) ?? 0,
                    initialCcLimitKurus: MoneyUtils.parseInputToKurus(_ccLimitCtrl.text) ?? 0,
                    monthlyLoanInstallmentKurus: MoneyUtils.parseInputToKurus(_loanMonthlyCtrl.text) ?? 0,
                    totalLoanDebtKurus: MoneyUtils.parseInputToKurus(_loanTotalCtrl.text) ?? 0,
                    regularMonthlyBillsKurus: MoneyUtils.parseInputToKurus(_regularBillsCtrl.text) ?? 0,
                    goalTitle: _goalTitleCtrl.text,
                    goalTargetKurus: MoneyUtils.parseInputToKurus(_goalTargetCtrl.text) ?? 0,
                  );
            },
            child: const Text('Kişisel Bütçemi Oluştur ve Başla'),
          ),
        ],
      ),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      DashboardTab(),
      TransactionsTab(),
      BudgetsTab(),
      ReportsTab(),
      ProfileTab(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_index]),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accentGold,
        foregroundColor: AppColors.darkBg,
        icon: const Icon(Icons.bolt_rounded),
        label: const Text('Hızlı İşlem', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => _showQuickActionSheet(context),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Ana Sayfa'),
          BottomNavigationBarItem(icon: Icon(Icons.swap_vert_circle_rounded), label: 'İşlemler'),
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart_rounded), label: 'Bütçem'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'Raporlar'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
        ],
      ),
    );
  }

  void _showQuickActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          runSpacing: 6,
          children: [
            const Text('Tek Dokunuşla Hızlı İşlem', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ListTile(
              leading: const Icon(Icons.add_circle, color: AppColors.positiveGreen),
              title: const Text('Gelir Ekle'),
              onTap: () {
                Navigator.pop(ctx);
                showTransactionDialog(context, TransactionType.income);
              },
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle, color: AppColors.expenseRed),
              title: const Text('Gider Ekle'),
              onTap: () {
                Navigator.pop(ctx);
                showTransactionDialog(context, TransactionType.expense);
              },
            ),
            ListTile(
              leading: const Icon(Icons.compare_arrows, color: AppColors.transferBlue),
              title: const Text('Hesaplar Arası Transfer / Kart Borcu Öde'),
              onTap: () {
                Navigator.pop(ctx);
                showTransactionDialog(context, TransactionType.transfer);
              },
            ),
            ListTile(
              leading: const Icon(Icons.credit_score, color: AppColors.warningOrange),
              title: const Text('Borç Ekle'),
              onTap: () {
                Navigator.pop(ctx);
                showAddDebtDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.savings, color: AppColors.accentGold),
              title: const Text('Birikim Ekle'),
              onTap: () {
                Navigator.pop(ctx);
                showTransactionDialog(context, TransactionType.savingsTransfer);
              },
            ),
          ],
        ),
      ),
    );
  }
}
