import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'db.dart';
import 'style.dart';

void _msg(BuildContext c, String t) {
  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));
}

String _two(int n) => n.toString().padLeft(2, '0');

/// يصدّر كشف حساب الشهر المحدد كملف PDF ويشاركه (واتساب، حفظ في الملفات، طباعة...)
Future<void> exportMonthPdf(BuildContext context, DateTime month) async {
  try {
    final box = context.findRenderObject() as RenderBox?;
    final from = DateTime(month.year, month.month);
    final to = DateTime(month.year, month.month + 1);
    final items = await DB.between(from, to);
    if (items.isEmpty) {
      _msg(context, 'لا توجد معاملات في هذا الشهر');
      return;
    }
    items.sort((a, b) => a.date.compareTo(b.date));
    final prev = await DB.balanceBefore(from);
    final income = items.where((t) => t.isIncome).fold<double>(0, (a, t) => a + t.amount);
    final expense = items.where((t) => !t.isIncome).fold<double>(0, (a, t) => a + t.amount);
    final balance = prev + income - expense;

    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
    final latinBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Bold.ttf'));

    final sky = PdfColor.fromInt(0xFF039BE5);
    final green = PdfColor.fromInt(0xFF2E7D32);
    final red = PdfColor.fromInt(0xFFD32F2F);
    final lightBg = PdfColor.fromInt(0xFFF1F8FD);
    final lightLine = PdfColor.fromInt(0xFFB3E5FC);

    // نص عربي (من اليمين لليسار)
    pw.Widget t(String s,
            {double size = 12,
            bool b = false,
            PdfColor color = PdfColors.black,
            pw.TextAlign align = pw.TextAlign.right}) =>
        pw.Text(s,
            textDirection: pw.TextDirection.rtl,
            textAlign: align,
            style: pw.TextStyle(font: b ? bold : regular, fontSize: size, color: color));

    // أرقام وتواريخ (من اليسار لليمين)
    pw.Widget n(String s,
            {double size = 12, bool b = false, PdfColor color = PdfColors.black}) =>
        pw.Text(s,
            textDirection: pw.TextDirection.ltr,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(font: b ? bold : regular, fontSize: size, color: color));

    pw.Widget box4(String label, double v, PdfColor c) => pw.Expanded(
          child: pw.Container(
            margin: const pw.EdgeInsets.symmetric(horizontal: 3),
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            decoration: pw.BoxDecoration(
              color: lightBg,
              border: pw.Border.all(color: lightLine, width: 0.8),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(children: [
              t(label, size: 12, color: PdfColors.grey800, align: pw.TextAlign.center),
              pw.SizedBox(height: 3),
              n(fmt(v), size: 16, b: true, color: c),
            ]),
          ),
        );

    pw.Widget cell(pw.Widget child, {PdfColor? bg, pw.Alignment align = pw.Alignment.center}) =>
        pw.Container(
          color: bg,
          alignment: align,
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: child,
        );

    // ملاحظة: التخطيط من اليسار لليمين، فنرتّب الأعمدة بصريًا من اليمين:
    // التاريخ | البيان | إيراد | مصروف  ← تُكتب هنا معكوسة
    final header = pw.TableRow(
      repeat: true,
      children: [
        cell(t('مصروف', b: true, color: PdfColors.white, align: pw.TextAlign.center), bg: sky),
        cell(t('إيراد', b: true, color: PdfColors.white, align: pw.TextAlign.center), bg: sky),
        cell(t('البيان', b: true, color: PdfColors.white, align: pw.TextAlign.center), bg: sky),
        cell(t('التاريخ', b: true, color: PdfColors.white, align: pw.TextAlign.center), bg: sky),
      ],
    );

    final rows = <pw.TableRow>[header];
    for (var i = 0; i < items.length; i++) {
      final x = items[i];
      final bg = i.isOdd ? lightBg : null;
      final d = x.date;
      rows.add(pw.TableRow(children: [
        cell(x.isIncome ? pw.SizedBox() : n(fmt(x.amount), b: true, color: red), bg: bg),
        cell(x.isIncome ? n(fmt(x.amount), b: true, color: green) : pw.SizedBox(), bg: bg),
        cell(t(x.note.isEmpty ? (x.isIncome ? 'إيراد' : 'مصروف') : x.note), bg: bg,
            align: pw.Alignment.centerRight),
        cell(n('${_two(d.day)}/${_two(d.month)}/${d.year}'), bg: bg),
      ]));
    }
    rows.add(pw.TableRow(children: [
      cell(n(fmt(expense), b: true, color: red), bg: lightLine),
      cell(n(fmt(income), b: true, color: green), bg: lightLine),
      cell(t('الإجمالي', b: true, align: pw.TextAlign.center), bg: lightLine),
      cell(pw.SizedBox(), bg: lightLine),
    ]));

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
              style: pw.TextStyle(font: regular, fontSize: 10, color: PdfColors.grey700)),
        ),
        build: (ctx) => [
          // الترويسة: الاسم يسارًا والشعار يمينًا (مثل التطبيق)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: pw.BoxDecoration(color: sky, borderRadius: pw.BorderRadius.circular(10)),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                t('الدخل والمنصرف', size: 20, b: true, color: PdfColors.white),
                pw.Text('Almoyasr Baby',
                    textDirection: pw.TextDirection.ltr,
                    style: pw.TextStyle(font: latinBold, fontSize: 20, color: PdfColors.white)),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Center(
            child: t('كشف حساب شهر ${kMonths[month.month - 1]} ${month.year}',
                size: 18, b: true, align: pw.TextAlign.center),
          ),
          pw.SizedBox(height: 12),
          // من اليمين: الرصيد السابق، الإيرادات، المصروفات، الرصيد الحالي
          pw.Row(children: [
            box4('الرصيد الحالي', balance, balance >= 0 ? green : red),
            box4('المصروفات', expense, red),
            box4('الإيرادات', income, green),
            box4('الرصيد السابق', prev, PdfColors.black),
          ]),
          pw.SizedBox(height: 14),
          pw.Table(
            border: pw.TableBorder.all(color: lightLine, width: 0.6),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.4),
              1: const pw.FlexColumnWidth(1.4),
              2: const pw.FlexColumnWidth(3.4),
              3: const pw.FlexColumnWidth(1.6),
            },
            defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
            children: rows,
          ),
          pw.SizedBox(height: 10),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: t(
                'تم إنشاء التقرير بتاريخ ${_two(DateTime.now().day)}/${_two(DateTime.now().month)}/${DateTime.now().year}',
                size: 10,
                color: PdfColors.grey700),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/AlmoyasrBaby_${month.year}-${_two(month.month)}.pdf');
    await f.writeAsBytes(bytes);
    await Share.shareXFiles(
      [XFile(f.path, mimeType: 'application/pdf')],
      text: 'كشف حساب ${kMonths[month.month - 1]} ${month.year}',
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  } catch (e) {
    _msg(context, 'تعذر إنشاء ملف PDF: $e');
  }
}
