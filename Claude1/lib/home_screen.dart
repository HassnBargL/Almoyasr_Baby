import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'add_screen.dart';
import 'backup.dart';
import 'db.dart';
import 'pdf_export.dart';
import 'promo_banner.dart';
import 'report_screen.dart';
import 'style.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Tx> _items = [];
  double _prev = 0;
  int _filter = 0; // 0 الكل، 1 إيرادات، 2 مصروفات
  String _query = '';
  final TextEditingController _search = TextEditingController();

  double get _income => _items.where((t) => t.isIncome).fold(0, (a, t) => a + t.amount);
  double get _expense => _items.where((t) => !t.isIncome).fold(0, (a, t) => a + t.amount);
  double get _balance => _prev + _income - _expense;

  List<Tx> get _visible => _items.where((t) {
        if (_filter == 1 && !t.isIncome) return false;
        if (_filter == 2 && t.isIncome) return false;
        if (_query.isNotEmpty && !t.note.toLowerCase().contains(_query.toLowerCase())) {
          return false;
        }
        return true;
      }).toList();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
    final d = await Navigator.push<DateTime>(
        context, MaterialPageRoute(builder: (_) => AddScreen(isIncome: income)));
    if (d != null) {
      _month = DateTime(d.year, d.month);
      _load();
    }
  }

  Future<void> _edit(Tx t) async {
    final d = await Navigator.push<DateTime>(
        context,
        MaterialPageRoute(builder: (_) => AddScreen(isIncome: t.isIncome, existing: t)));
    if (d != null) {
      _month = DateTime(d.year, d.month);
      _load();
    }
  }

  Future<void> _duplicate(Tx t) async {
    final now = DateTime.now();
    await DB.insert(Tx(isIncome: t.isIncome, amount: t.amount, note: t.note, date: now));
    _month = DateTime(now.year, now.month);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم نسخ المعاملة بتاريخ اليوم')));
  }

  Future<bool> _confirmDelete(Tx t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المعاملة'),
        content: Text(
            'هل تريد حذف "${t.note.isEmpty ? (t.isIncome ? 'إيراد' : 'مصروف') : t.note}" بقيمة ${fmt(t.amount)}؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _delete(Tx t) async {
    if (await _confirmDelete(t)) {
      await DB.delete(t.id!);
      _load();
    }
  }

  // ───────────────────────── الواجهة ─────────────────────────

  AppBar _appBar() => AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 66,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleSpacing: 18,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kSky, kSkyLight],
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
            ),
          ),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            // يمين: الشعار
            Text(
              'Almoyasr Baby',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
            ),
            // شمال: الاسم
            Text(
              'الدخل والمنصرف',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
      );

  Widget _card(Widget child) => Card(
        elevation: 1.5,
        margin: EdgeInsets.zero,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      appBar: _appBar(),
      backgroundColor: kBg,
      bottomNavigationBar:
          Column(mainAxisSize: MainAxisSize.min, children: [_bottomBar(), const PromoBanner()]),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(children: [
            Expanded(child: _actionCard('إيراد', Icons.add_circle_outline, kGreen, () => _add(true))),
            const SizedBox(width: 12),
            Expanded(child: _actionCard('مصروف', Icons.remove_circle_outline, kRed, () => _add(false))),
          ]),
          const SizedBox(height: 12),
          _card(Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_right, size: 30)),
                Text('${kMonths[_month.month - 1]} ${_month.year}',
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_left, size: 30)),
              ]),
            ),
            const Divider(height: 1),
            Container(
              width: double.infinity,
              color: const Color(0xFFE1F5FE),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              child: Column(children: [
                const Text('الرصيد الحالي', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(fmt(_balance),
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: _balance >= 0 ? kGreen : kRed)),
                ),
              ]),
            ),
            const Divider(height: 1),
            Row(children: [
              _sum('الإيرادات', _income, kGreen, Icons.arrow_downward),
              Container(width: 1, height: 64, color: const Color(0xFFE0E0E0)),
              _sum('المصروفات', _expense, kRed, Icons.arrow_upward),
            ]),
            const Divider(height: 1),
            Container(
              width: double.infinity,
              color: const Color(0xFFF5FAFD),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(child: _mini('الرصيد السابق', _prev)),
                Expanded(child: _mini('صافي الشهر', _income - _expense)),
              ]),
            ),
          ])),
          const SizedBox(height: 12),
          _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 14, 0),
              child: Row(children: [
                const Text('المعاملات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => exportMonthPdf(context, _month),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'بحث في الملاحظات',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Wrap(spacing: 8, children: [
                _chip('الكل', 0),
                _chip('إيرادات', 1),
                _chip('مصروفات', 2),
              ]),
            ),
            const Divider(height: 1),
            if (_items.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('لا توجد معاملات', style: TextStyle(fontSize: 16))))
            else if (visible.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('لا توجد نتائج مطابقة', style: TextStyle(fontSize: 16)))),
            for (final t in visible)
              Dismissible(
                key: ValueKey(t.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: kRed,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (_) => _confirmDelete(t),
                onDismissed: (_) async {
                  await DB.delete(t.id!);
                  _load();
                },
                child: ListTile(
                  onTap: () => _edit(t),
                  leading: CircleAvatar(
                    backgroundColor: t.isIncome ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                    child: Icon(t.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                        color: t.isIncome ? kGreen : kRed),
                  ),
                  title: Text(t.note.isEmpty ? (t.isIncome ? 'إيراد' : 'مصروف') : t.note,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  subtitle: Text('${t.date.day} ${kMonths[t.date.month - 1]} ${t.date.year}',
                      style: const TextStyle(fontSize: 14)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(fmt(t.amount),
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: t.isIncome ? kGreen : kRed)),
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') {
                          _edit(t);
                        } else if (v == 'copy') {
                          _duplicate(t);
                        } else {
                          _delete(t);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('تعديل')),
                        PopupMenuItem(value: 'copy', child: Text('نسخ لليوم')),
                        PopupMenuItem(value: 'delete', child: Text('حذف')),
                      ],
                    ),
                  ]),
                ),
              ),
          ])),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _chip(String label, int v) => ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        selected: _filter == v,
        selectedColor: const Color(0xFFB3E5FC),
        onSelected: (_) => setState(() => _filter = v),
      );

  Widget _bottomBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  foregroundColor: kSky,
                  side: const BorderSide(color: kSky)),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ReportScreen())),
              icon: const Icon(Icons.bar_chart),
              label: const Text('التقرير', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  foregroundColor: kSky,
                  side: const BorderSide(color: kSky)),
              onPressed: _backupSheet,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('نسخة احتياطية',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
            leading: const Icon(Icons.picture_as_pdf),
            title: const Text('تصدير تقرير الشهر PDF'),
            onTap: () {
              Navigator.pop(sheet);
              exportMonthPdf(context, _month);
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

  Widget _actionCard(String title, IconData icon, Color c, VoidCallback onTap) => Material(
        color: c,
        elevation: 2,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 30, color: Colors.white),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
            ]),
          ),
        ),
      );

  Widget _sum(String label, double v, Color c, IconData icon) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 20, color: c),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(fmt(v), style: TextStyle(color: c, fontSize: 30, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
      );

  Widget _mini(String label, double v) => Column(children: [
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.black54)),
        Text(fmt(v),
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: v < 0 ? kRed : Colors.black87)),
      ]);
}
