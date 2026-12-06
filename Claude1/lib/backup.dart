import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'db.dart';

void _msg(BuildContext c, String t) {
  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));
}

/// تصدير كل المعاملات لملف JSON ومشاركته (واتساب، إيميل، Drive، حفظ في الملفات...)
Future<void> exportBackup(BuildContext context) async {
  try {
    final box = context.findRenderObject() as RenderBox?;
    final all = await DB.all();
    if (all.isEmpty) {
      _msg(context, 'لا توجد بيانات لتصديرها');
      return;
    }
    final data = jsonEncode({
      'app': 'simple_ledger',
      'version': 1,
      'exported': DateTime.now().toIso8601String(),
      'items': all.map((t) => t.toMap()).toList(),
    });
    final d = DateTime.now();
    final stamp =
        '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/ledger_backup_$stamp.json');
    await f.writeAsString(data);
    await Share.shareXFiles(
      [XFile(f.path, mimeType: 'application/json')],
      text: 'نسخة احتياطية - ${all.length} معاملة',
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  } catch (e) {
    _msg(context, 'تعذر التصدير: $e');
  }
}

/// استيراد ملف نسخة احتياطية. يرجع true لو تغيرت البيانات.
Future<bool> importBackup(BuildContext context) async {
  try {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = res?.files.single.path;
    if (path == null) return false;

    final j = jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
    if (j['app'] != 'simple_ledger' || j['items'] is! List) {
      _msg(context, 'الملف ليس نسخة احتياطية صحيحة');
      return false;
    }
    final items = (j['items'] as List).map((e) {
      final m = e as Map<String, dynamic>;
      return Tx(
        isIncome: m['type'] == 1,
        amount: (m['amount'] as num).toDouble(),
        note: (m['note'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
      );
    }).toList();

    if (!context.mounted) return false;
    final choice = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('استيراد نسخة احتياطية'),
        content: Text('يحتوي الملف على ${items.length} معاملة.\n\n'
            'دمج: يضيف المعاملات الجديدة فقط ويحتفظ بالموجود.\n'
            'استبدال: يحذف كل البيانات الحالية ويضع بيانات الملف.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, 'merge'), child: const Text('دمج')),
          TextButton(
              onPressed: () => Navigator.pop(context, 'replace'),
              child: const Text('استبدال', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (choice == null) return false;

    final added = await DB.restore(items, replace: choice == 'replace');
    _msg(context, 'تم الاستيراد: $added معاملة');
    return true;
  } catch (e) {
    _msg(context, 'تعذر الاستيراد: ملف غير صالح');
    return false;
  }
}

/// تصدير جدول CSV يفتح مباشرة في Excel (يدعم العربي)
Future<void> exportCsv(BuildContext context) async {
  try {
    final box = context.findRenderObject() as RenderBox?;
    final all = await DB.all();
    if (all.isEmpty) {
      _msg(context, 'لا توجد بيانات لتصديرها');
      return;
    }
    String q(String v) => '"${v.replaceAll('"', '""')}"';
    String two(int n) => n.toString().padLeft(2, '0');
    final b = StringBuffer('\uFEFF');
    b.writeln('التاريخ,النوع,القيمة,الملاحظة');
    for (final t in all) {
      final d = t.date;
      b.writeln('${d.year}-${two(d.month)}-${two(d.day)},'
          '${t.isIncome ? 'إيراد' : 'مصروف'},${t.amount},${q(t.note)}');
    }
    final dir = await getTemporaryDirectory();
    final n = DateTime.now();
    final f = File('${dir.path}/ledger_${n.year}${two(n.month)}${two(n.day)}.csv');
    await f.writeAsString(b.toString());
    await Share.shareXFiles(
      [XFile(f.path, mimeType: 'text/csv')],
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  } catch (e) {
    _msg(context, 'تعذر التصدير: $e');
  }
}
