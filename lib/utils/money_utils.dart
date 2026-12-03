import 'package:intl/intl.dart';

class MoneyUtils {
  /// TL tutarini kurusa (tam sayi) cevirir (Orn: 150.75 -> 15075)
  static int tlToKurus(double tl) {
    return (tl * 100).round();
  }

  /// Metin girdisini kurusa cevirir (Virgul ve nokta destekli)
  static int? parseInputToKurus(String raw) {
    final cleaned = raw.trim().replaceAll(' ', '');
    if (cleaned.isEmpty) return null;

    String normalized = cleaned;
    if (cleaned.contains(',') && cleaned.contains('.')) {
      // Orn: 15.000,50 -> 15000.50
      normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else if (cleaned.contains(',')) {
      normalized = cleaned.replaceAll(',', '.');
    }

    final val = double.tryParse(normalized);
    if (val == null) return null;
    return (val * 100).round();
  }

  /// Kurusu double TL degerine cevirir
  static double kurusToTl(int kurus) {
    return kurus / 100.0;
  }

  /// Kurus degerini formatli para birimi metnine donusturur (Orn: ₺15.420,50)
  static String formatKurus(int kurus, {String symbol = '₺', bool showSign = false}) {
    final isNegative = kurus < 0;
    final absVal = kurus.abs() / 100.0;
    final formatter = NumberFormat.currency(
      locale: 'tr_TR',
      symbol: '',
      decimalDigits: 2,
    );
    final formatted = formatter.format(absVal).trim();
    if (isNegative) {
      return '-$symbol$formatted';
    }
    if (showSign && kurus > 0) {
      return '+$symbol$formatted';
    }
    return '$symbol$formatted';
  }
}
