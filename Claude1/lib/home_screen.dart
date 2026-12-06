import 'package:flutter/material.dart';
import 'db.dart';
import 'add_screen.dart';
import 'promo_banner.dart';
import 'report_screen.dart';
import 'backup.dart';

const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

String fmt(double v) {
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Tx> _items = [];
  double _prev = 0;

  double get _income => _items.where((t) => t.isIncome).fold(0, (a, t) => a + t.amount);
  double get _expense => _items.where((t) => !t.isIncome).fold(0, (a, t) => a + t.amount);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final next = DateTime(_month.year, _month.month + 1);
    final items = await DB.between(_month, next);
    final prev = await DB.balanceBefore(_month);
    if (!mounted) return;
    setState(() {
      _items = items;
      _prev = prev;
    });
  }

  void _shift(int d) {
    _month = DateTime(_month.year, _month.month + d);
    _load();
  }

  Future<void> _add(bool income) async {
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => AddScreen(isIncome: income)));
    if (ok == true) {
      _month = DateTime(DateTime.now().year, DateTime.now().month);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF2E7D32);
    const red = Color(0xFFD32F2F);
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإيرادات والمصروفات'),
        backgroundColor: const Color(0xFF0288D1),
        foregroundColor: Colors.white,
      ),
      backgroundColor: const Color(0xFFF1F3F6),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [_bottomBar(), const PromoBanner()]),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(children: [
            Expanded(child: _actionCard('إضافة الإيرادات', Icons.add_circle_outline, green, () => _add(true))),
            const SizedBox(width: 12),
            Expanded(child: _actionCard('إضافة المصروفات', Icons.remove_circle_outline, red, () => _add(false))),
          ]),
          const SizedBox(height: 12),
          Card(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_right)),
                  Text('${_months[_month.month - 1]} ${_month.year}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_left)),
                ]),
              ),
              const Divider(height: 1),
              Container(
                width: double.infinity,
                color: (_prev + _income - _expense) >= 0 ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(children: [
                  const Text('الرصيد الحالي', style: TextStyle(fontSize: 15)),
                  Text(fmt(_prev + _income - _expense),
                      style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: (_prev + _income - _expense) >= 0 ? green : red)),
                ]),
              ),
              const Divider(height: 1),
              Row(children: [
                _sum('الإيرادات', _income, green),
                _sum('المصروفات', _expense, red),
                _sum('الرصيد', _prev + _income - _expense, Colors.black87),
              ]),
              const Divider(height: 1),
              ListTile(
                dense: true,
                title: const Text('الرصيد السابق'),
                trailing: Text(fmt(_prev), style: const TextStyle(fontSize: 16)),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text('المعاملات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const Divider(height: 1),
              if (_items.isEmpty)
                const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد معاملات'))),
              for (final t in _items)
                Dismissible(
                  key: ValueKey(t.id),
                  background: Container(color: red),
                  onDismissed: (_) async {
                    await DB.delete(t.id!);
                    _load();
                  },
                  child: ListTile(
                    title: Text(t.note.isEmpty ? (t.isIncome ? 'إيراد' : 'مصروف') : t.note),
                    subtitle: Text('${t.date.day} ${_months[t.date.month - 1]} ${t.date.year}'),
                    trailing: Text(fmt(t.amount),
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold, color: t.isIncome ? green : red)),
                  ),
                ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ReportScreen())),
              icon: const Icon(Icons.bar_chart),
              label: const Text('التقرير'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _backupSheet,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('نسخة احتياطية'),
            ),
          ),
        ]),
      );

  void _backupSheet() {
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('تصدير نسخة احتياطية'),
            onTap: () {
              Navigator.pop(sheet);
              exportBackup(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('استيراد نسخة احتياطية'),
            onTap: () async {
              Navigator.pop(sheet);
              if (await importBackup(context)) _load();
            },
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('تصدير إلى Excel'),
            onTap: () {
              Navigator.pop(sheet);
              exportCsv(context);
            },
          ),
        ]),
      ),
    );
  }

  Widget _actionCard(String title, IconData icon, Color c, VoidCallback onTap) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(children: [
              Icon(icon, size: 40, color: c),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
      );

  Widget _sum(String label, double v, Color c) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [
            Text(label, style: TextStyle(color: c, fontSize: 15)),
            const SizedBox(height: 6),
            Text(fmt(v), style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.bold)),
          ]),
        ),
      );
}
