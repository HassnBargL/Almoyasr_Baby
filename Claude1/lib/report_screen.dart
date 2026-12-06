import 'package:flutter/material.dart';
import 'db.dart';
import 'home_screen.dart' show fmt;

const _mn = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

class _M {
  final String label;
  final double inc, exp;
  _M(this.label, this.inc, this.exp);
  double get net => inc - exp;
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  List<_M>? _months;

  @override
  void initState() {
    super.initState();
    DB.monthly().then((rows) {
      final list = rows.map((r) {
        final p = (r['m'] as String).split('-');
        return _M('${_mn[int.parse(p[1]) - 1]} ${p[0]}',
            (r['inc'] as num).toDouble(), (r['exp'] as num).toDouble());
      }).toList();
      if (mounted) setState(() => _months = list);
    });
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF2E7D32);
    const red = Color(0xFFD32F2F);
    final ms = _months;
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقرير الشهري'),
        backgroundColor: const Color(0xFF0288D1),
        foregroundColor: Colors.white,
      ),
      backgroundColor: const Color(0xFFF1F3F6),
      body: ms == null
          ? const Center(child: CircularProgressIndicator())
          : ms.isEmpty
              ? const Center(child: Text('لا توجد بيانات'))
              : _body(ms, green, red),
    );
  }

  Widget _body(List<_M> ms, Color green, Color red) {
    final n = ms.length;
    final avgInc = ms.fold<double>(0, (a, m) => a + m.inc) / n;
    final avgExp = ms.fold<double>(0, (a, m) => a + m.exp) / n;
    final best = ms.reduce((a, b) => a.net >= b.net ? a : b);
    final worst = ms.reduce((a, b) => a.net <= b.net ? a : b);
    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('المتوسط الشهري ($n شهر)',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _row('متوسط الإيرادات', fmt(avgInc), green),
            _row('متوسط المصروفات', fmt(avgExp), red),
            _row('متوسط الصافي', fmt(avgInc - avgExp), Colors.black87),
            const Divider(height: 24),
            _row('أكبر شهر (صافي)', '${best.label}: ${fmt(best.net)}', green),
            _row('أصغر شهر (صافي)', '${worst.label}: ${fmt(worst.net)}', red),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.all(14),
            child: Align(
                alignment: Alignment.centerRight,
                child: Text('إجمالي كل شهر',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          ),
          const Divider(height: 1),
          for (final m in ms)
            ListTile(
              title: Text(m.label),
              subtitle: Text('إيرادات ${fmt(m.inc)}  |  مصروفات ${fmt(m.exp)}'),
              trailing: Text(fmt(m.net),
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold, color: m.net >= 0 ? green : red)),
            ),
        ]),
      ),
    ]);
  }

  Widget _row(String k, String v, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k),
          Text(v, style: TextStyle(color: c, fontWeight: FontWeight.bold)),
        ]),
      );
}
