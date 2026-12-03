import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/finance_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../accounts/accounts_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final settings = provider.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        const Text('Profil ve Uygulama Ayarları', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_rounded, color: AppColors.accentGold),
                title: const Text('Hesap Yönetimi'),
                subtitle: Text('${provider.accounts.length} aktif hesap tanımlı'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountsScreen())),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.calendar_month_rounded, color: AppColors.positiveGreen),
                title: const Text('Maaş Ödeme Günü'),
                subtitle: Text('Her ayın ${settings.salaryDay}. günü'),
                trailing: DropdownButton<int>(
                  value: settings.salaryDay,
                  underline: const SizedBox.shrink(),
                  items: List.generate(31, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}. Gün'))),
                  onChanged: (val) {
                    if (val != null) {
                      provider.updateSettings(settings.copyWith(salaryDay: val));
                    }
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.currency_exchange_rounded, color: AppColors.transferBlue),
                title: const Text('Varsayılan Para Birimi'),
                trailing: DropdownButton<String>(
                  value: settings.currencySymbol,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: '₺', child: Text('Türk Lirası (₺)')),
                    DropdownMenuItem(value: '\$', child: Text('ABD Doları (\$)')),
                    DropdownMenuItem(value: '€', child: Text('Euro (€)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      provider.updateSettings(settings.copyWith(currencySymbol: val));
                    }
                  },
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded, color: AppColors.accentGold),
                title: const Text('Koyu Bankacılık Teması'),
                subtitle: const Text('Siyah, koyu lacivert ve antrasit görünüm'),
                value: settings.isDarkMode,
                onChanged: (val) => provider.updateSettings(settings.copyWith(isDarkMode: val)),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_rounded, color: AppColors.warningOrange),
                title: const Text('Akıllı Harcama ve Ödeme Bildirimleri'),
                subtitle: const Text('Günlük limit, bütçe ve son ödeme tarihi uyarıları'),
                value: settings.notificationsEnabled,
                onChanged: (val) async {
                  if (val) {
                    await NotificationService.instance.requestPermissions();
                  }
                  await provider.updateSettings(settings.copyWith(notificationsEnabled: val));
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('Veri Güvenliği ve Yedekleme', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.cloud_download_rounded, color: AppColors.positiveGreen),
                title: const Text('JSON Yedek Oluştur ve Dışa Aktar'),
                subtitle: const Text('Tüm hesap, işlem, borç ve hedefleri yedekler'),
                onTap: () async {
                  final jsonStr = await provider.exportBackupJson();
                  final dir = await getTemporaryDirectory();
                  final file = File(p.join(dir.path, 'BirikimZamani_Yedek.json'));
                  await file.writeAsString(jsonStr);
                  await Share.shareXFiles([XFile(file.path)], text: 'Birikim Zamanı JSON Veritabanı Yedeği');
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restore_page_rounded, color: AppColors.transferBlue),
                title: const Text('Yedekten Verileri Geri Yükle (JSON)'),
                subtitle: const Text('Daha önce alınan yedek dosyasını içe aktarır'),
                onTap: () async {
                  final result = await FilePicker.platform.pickFiles(type: FileType.any);
                  if (result != null && result.files.single.path != null) {
                    try {
                      final content = await File(result.files.single.path!).readAsString();
                      await provider.importBackupJson(content);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Veriler başarıyla geri yüklendi!')),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Yedek yükleme hatası: $e')),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Card(
          child: ListTile(
            leading: Icon(Icons.verified_user_rounded, color: AppColors.accentGold),
            title: Text('BİRİKİM ZAMANI v1.0.0'),
            subtitle: Text(
              'Paranı yönet, geleceğini planla.
Tüm verileriniz banka bağlantısı olmadan %100 cihazınızda çevrimdışı ve güvenli SQLite veritabanında saklanır.',
            ),
          ),
        ),
      ],
    );
  }
}
