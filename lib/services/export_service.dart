import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../utils/money_utils.dart';
import 'financial_calculator.dart';

class ExportService {
  static Future<void> exportAndSharePdf({
    required FinancialSummary summary,
    required List<TransactionModel> transactions,
    required List<AccountModel> accounts,
    required List<CategoryModel> categories,
    required String currencySymbol,
  }) async {
    final doc = pw.Document();
    final fontRegular = await PdfGoogleFonts.robotoRegular();
    final fontBold = await PdfGoogleFonts.robotoBold();
    final dateFmt = DateFormat('dd.MM.yyyy');

    final accMap = {for (final a in accounts) a.id: a.name};
    final catMap = {for (final c in categories) c.id: c.name};

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('BİRİKİM ZAMANI', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Finansal Durum ve İşlem Raporu', style: const pw.TextStyle(fontSize: 11)),
                  ],
                ),
                pw.Text('Tarih: ${dateFmt.format(DateTime.now())}'),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('FİNANSAL ÖZET', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
                pw.SizedBox(height: 6),
                pw.Text('Kullanılabilir Bakiye: ${MoneyUtils.formatKurus(summary.totalAvailableLiquidKurus, symbol: currencySymbol)}'),
                pw.Text('Toplam Varlıklar: ${MoneyUtils.formatKurus(summary.totalAssetsKurus, symbol: currencySymbol)}'),
                pw.Text('Toplam Borçlar: ${MoneyUtils.formatKurus(summary.totalAllDebtsKurus, symbol: currencySymbol)}'),
                pw.Text('Bu Ay Gelir: ${MoneyUtils.formatKurus(summary.monthlyIncomeKurus, symbol: currencySymbol)}'),
                pw.Text('Bu Ay Gider: ${MoneyUtils.formatKurus(summary.monthlyExpenseKurus, symbol: currencySymbol)}'),
                pw.Text('Günlük Harcama Limiti: ${MoneyUtils.formatKurus(summary.dailySpendingLimitKurus, symbol: currencySymbol)}'),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text('SON İŞLEMLER', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Tarih', 'Tür', 'Kategori', 'Hesap', 'Açıklama', 'Tutar'],
            data: transactions.take(100).map((tx) {
              return [
                dateFmt.format(tx.date),
                tx.typeLabel,
                tx.categoryId != null ? (catMap[tx.categoryId] ?? '-') : '-',
                accMap[tx.accountId] ?? '-',
                tx.description,
                MoneyUtils.formatKurus(tx.amountKurus, symbol: currencySymbol),
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'BirikimZamani_Rapor.pdf'));
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Birikim Zamanı PDF Finans Raporu');
  }

  static Future<void> exportAndShareExcel({
    required FinancialSummary summary,
    required List<TransactionModel> transactions,
    required List<AccountModel> accounts,
    required List<CategoryModel> categories,
    required String currencySymbol,
  }) async {
    final excel = Excel.createExcel();
    final ozetSheet = excel['Finansal Ozet'];
    final islemSheet = excel['Islemler'];
    excel.delete('Sheet1');

    ozetSheet.appendRow([TextCellValue('BİRİKİM ZAMANI - FİNANSAL ÖZET')]);
    ozetSheet.appendRow([TextCellValue('Kalem'), TextCellValue('Tutar')]);
    ozetSheet.appendRow([
      TextCellValue('Kullanılabilir Bakiye'),
      TextCellValue(MoneyUtils.formatKurus(summary.totalAvailableLiquidKurus, symbol: currencySymbol)),
    ]);
    ozetSheet.appendRow([
      TextCellValue('Toplam Nakit'),
      TextCellValue(MoneyUtils.formatKurus(summary.totalCashKurus, symbol: currencySymbol)),
    ]);
    ozetSheet.appendRow([
      TextCellValue('Banka Hesapları Toplamı'),
      TextCellValue(MoneyUtils.formatKurus(summary.totalBankKurus, symbol: currencySymbol)),
    ]);
    ozetSheet.appendRow([
      TextCellValue('Kredi Kartı Borçları'),
      TextCellValue(MoneyUtils.formatKurus(summary.totalCreditCardDebtKurus, symbol: currencySymbol)),
    ]);
    ozetSheet.appendRow([
      TextCellValue('Aylık Toplam Gelir'),
      TextCellValue(MoneyUtils.formatKurus(summary.monthlyIncomeKurus, symbol: currencySymbol)),
    ]);
    ozetSheet.appendRow([
      TextCellValue('Aylık Toplam Gider'),
      TextCellValue(MoneyUtils.formatKurus(summary.monthlyExpenseKurus, symbol: currencySymbol)),
    ]);

    final accMap = {for (final a in accounts) a.id: a.name};
    final catMap = {for (final c in categories) c.id: c.name};
    final dateFmt = DateFormat('dd.MM.yyyy');

    islemSheet.appendRow([
      TextCellValue('Tarih'),
      TextCellValue('İşlem Türü'),
      TextCellValue('Kategori'),
      TextCellValue('Hesap'),
      TextCellValue('Açıklama'),
      TextCellValue('Tutar (TL)'),
    ]);

    for (final tx in transactions) {
      islemSheet.appendRow([
        TextCellValue(dateFmt.format(tx.date)),
        TextCellValue(tx.typeLabel),
        TextCellValue(tx.categoryId != null ? (catMap[tx.categoryId] ?? '-') : '-'),
        TextCellValue(accMap[tx.accountId] ?? '-'),
        TextCellValue(tx.description),
        DoubleCellValue(MoneyUtils.kurusToTl(tx.amountKurus)),
      ]);
    }

    final fileBytes = excel.save();
    if (fileBytes == null) return;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'BirikimZamani_Rapor.xlsx'));
    await file.writeAsBytes(fileBytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Birikim Zamanı Excel Finans Raporu');
  }
}
