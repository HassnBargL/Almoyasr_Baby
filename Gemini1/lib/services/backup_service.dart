import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../db/database_helper.dart';
import '../models/transaction_item.dart';

class BackupService {
  /// تصدير كل البيانات إلى ملف JSON ومشاركته/حفظه في أي مكان (واتساب، درايف، ذاكرة الهاتف...)
  static Future<int> exportBackupAndShare() async {
    final items = await DatabaseHelper.instance.getAllTransactionsOldestFirst();

    final payload = {
      'app': 'simple_budget_almoyassar',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'count': items.length,
      'transactions': items.map((e) => e.toBackupMap()).toList(),
    };

    final jsonString = const JsonEncoder.withIndent('  ').convert(payload);
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filePath = join(dir.path, 'almoyassar_budget_backup_$stamp.json');

    final file = File(filePath);
    await file.writeAsString(jsonString, encoding: utf8);

    await Share.shareXFiles(
      [XFile(filePath, mimeType: 'application/json')],
      subject: 'نسخة احتياطية - تطبيق الإيرادات والمصروفات',
      text: 'ملف النسخة الاحتياطية لبيانات الإيرادات والمصروفات (${items.length} معاملة)',
    );

    return items.length;
  }

  /// تصدير المعاملات والتقرير الشهري إلى ملف Excel (.xlsx) ومشاركته أو حفظه
  static Future<int> exportToExcelAndShare() async {
    final items = await DatabaseHelper.instance.getAllTransactionsOldestFirst();
    final monthly = await DatabaseHelper.instance.getMonthlySummaries();

    final excel = Excel.createExcel();

    // ورقة 1: المعاملات
    final Sheet txSheet = excel['المعاملات'];
    excel.setDefaultSheet('المعاملات');
    if (excel.tables.containsKey('Sheet1') && excel.tables.length > 1) {
      excel.delete('Sheet1');
    }

    txSheet.appendRow([
      TextCellValue('م'),
      TextCellValue('النوع'),
      TextCellValue('القيمة'),
      TextCellValue('الملاحظة'),
      TextCellValue('التاريخ والوقت'),
    ]);

    double totalIncome = 0;
    double totalExpense = 0;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final isIncome = item.type == 'income';
      if (isIncome) {
        totalIncome += item.amount;
      } else {
        totalExpense += item.amount;
      }

      txSheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(isIncome ? 'إيراد' : 'مصروف'),
        DoubleCellValue(item.amount),
        TextCellValue(item.note),
        TextCellValue(item.createdAt),
      ]);
    }

    txSheet.appendRow([
      TextCellValue(''),
      TextCellValue('إجمالي الإيرادات'),
      DoubleCellValue(totalIncome),
      TextCellValue('إجمالي المصروفات'),
      DoubleCellValue(totalExpense),
    ]);

    txSheet.appendRow([
      TextCellValue(''),
      TextCellValue('صافي الرصيد'),
      DoubleCellValue(totalIncome - totalExpense),
      TextCellValue(''),
      TextCellValue(''),
    ]);

    // ورقة 2: التقرير الشهري
    final Sheet monthSheet = excel['التقرير الشهري'];
    monthSheet.appendRow([
      TextCellValue('الشهر'),
      TextCellValue('إجمالي الإيرادات'),
      TextCellValue('إجمالي المصروفات'),
      TextCellValue('الصافي'),
    ]);

    for (final m in monthly) {
      monthSheet.appendRow([
        TextCellValue(m.monthKey),
        DoubleCellValue(m.income),
        DoubleCellValue(m.expense),
        DoubleCellValue(m.net),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) {
      throw Exception('تعذر إنشاء ملف Excel.');
    }

    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filePath = join(dir.path, 'almoyassar_budget_$stamp.xlsx');

    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles(
      [
        XFile(
          filePath,
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
      ],
      subject: 'تقرير الإيرادات والمصروفات - Excel',
      text: 'ملف Excel لتقرير الإيرادات والمصروفات (${items.length} معاملة)',
    );

    return items.length;
  }

  /// اختيار ملف نسخة احتياطية وقراءة محتواه والتحقق من صحته قبل الاستيراد
  static Future<List<TransactionItem>?> pickAndParseBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final picked = result.files.first;
    String rawContent;

    if (picked.bytes != null) {
      rawContent = utf8.decode(picked.bytes!);
    } else if (picked.path != null) {
      rawContent = await File(picked.path!).readAsString(encoding: utf8);
    } else {
      throw const FormatException('تعذر قراءة الملف المختار.');
    }

    final decoded = jsonDecode(rawContent);
    if (decoded is! Map<String, dynamic> || decoded['transactions'] is! List) {
      throw const FormatException('صيغة ملف النسخة الاحتياطية غير صحيحة.');
    }

    final rawList = decoded['transactions'] as List;
    final parsedItems = <TransactionItem>[];

    for (final entry in rawList) {
      if (entry is Map<String, dynamic>) {
        final type = (entry['type'] as String?) ?? '';
        final amount = (entry['amount'] as num?)?.toDouble();
        final note = (entry['note'] as String?) ?? '';
        final createdAt = (entry['created_at'] as String?) ?? DateTime.now().toIso8601String();

        if ((type == 'income' || type == 'expense') && amount != null && amount > 0) {
          parsedItems.add(
            TransactionItem(
              type: type,
              amount: amount,
              note: note,
              createdAt: createdAt,
            ),
          );
        }
      }
    }

    return parsedItems;
  }

  /// تنفيذ الاستيراد إما بالدمج أو بالاستبدال الكامل
  static Future<int> restoreItems(
    List<TransactionItem> items, {
    required bool replaceExisting,
  }) async {
    await DatabaseHelper.instance.importTransactions(
      items,
      replaceExisting: replaceExisting,
    );
    return items.length;
  }
}
