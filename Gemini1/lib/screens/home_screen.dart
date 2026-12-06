import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/transaction_item.dart';
import '../services/backup_service.dart';
import '../widgets/developer_promo_banner.dart';
import 'add_transaction_screen.dart';
import 'monthly_report_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double totalIncome = 0;
  double totalExpense = 0;
  double balance = 0;

  double currentMonthIncome = 0;
  double currentMonthExpense = 0;
  double currentMonthNet = 0;

  List<TransactionItem> transactions = [];
  bool isLoading = true;

  final NumberFormat _numberFormat = NumberFormat('#,##0.##');

  static const List<String> _arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  String get _currentMonthLabel {
    final now = DateTime.now();
    return '${_arabicMonths[now.month - 1]} ${now.year}';
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    final totals = await DatabaseHelper.instance.getTotals();
    final monthTotals = await DatabaseHelper.instance.getCurrentMonthTotals();
    final items = await DatabaseHelper.instance.getAllTransactions();

    setState(() {
      totalIncome = totals['income'] ?? 0;
      totalExpense = totals['expense'] ?? 0;
      balance = totals['balance'] ?? 0;

      currentMonthIncome = monthTotals['income'] ?? 0;
      currentMonthExpense = monthTotals['expense'] ?? 0;
      currentMonthNet = monthTotals['net'] ?? 0;

      transactions = items;
      isLoading = false;
    });
  }

  Future<void> _openAddScreen(String type) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(type: type),
      ),
    );

    if (saved == true) {
      _loadData();
    }
  }

  void _openMonthlyReport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MonthlyReportScreen(),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : const Color(0xFF0D8ABC),
      ),
    );
  }

  Future<void> _exportExcel() async {
    try {
      final count = await BackupService.exportToExcelAndShare();
      _showSnack('تم إنشاء ملف Excel ($count معاملة) وجاهز للمشاركة أو الحفظ.');
    } catch (_) {
      _showSnack('حدث خطأ أثناء تصدير ملف Excel.', isError: true);
    }
  }

  Future<void> _exportBackup() async {
    try {
      final count = await BackupService.exportBackupAndShare();
      _showSnack('تم تجهيز النسخة الاحتياطية ($count معاملة) للمشاركة أو الحفظ.');
    } catch (_) {
      _showSnack('حدث خطأ أثناء تصدير النسخة الاحتياطية.', isError: true);
    }
  }

  Future<void> _importBackup() async {
    try {
      final items = await BackupService.pickAndParseBackupFile();
      if (items == null) return;

      if (items.isEmpty) {
        _showSnack('الملف المختار لا يحتوي على معاملات صالحة.', isError: true);
        return;
      }

      if (!mounted) return;
      final mode = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('استيراد نسخة احتياطية'),
          content: Text(
            'تم العثور على ${items.length} معاملة في ملف النسخة الاحتياطية.\nكيف تريد استيرادها؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: const Text('دمج مع البيانات الحالية'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'replace'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D8ABC),
                foregroundColor: Colors.white,
              ),
              child: const Text('استبدال الكل'),
            ),
          ],
        ),
      );

      if (mode == null) return;

      final restoredCount = await BackupService.restoreItems(
        items,
        replaceExisting: mode == 'replace',
      );
      await _loadData();
      _showSnack('تم استيراد $restoredCount معاملة بنجاح.');
    } on FormatException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack('تعذر استيراد الملف، تأكد من اختيار ملف نسخة احتياطية صحيح (.json).', isError: true);
    }
  }

  void _showBackupOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'النسخة الاحتياطية ونقل البيانات',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE3F2FD),
                  child: Icon(Icons.upload_file_rounded, color: Color(0xFF0D8ABC)),
                ),
                title: const Text(
                  'تصدير ومشاركة نسخة احتياطية',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'احفظ ملف البيانات على جهازك أو أرسله لنفسك عبر واتساب / Google Drive',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _exportBackup();
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F5E9),
                  child: Icon(Icons.download_for_offline_rounded, color: Color(0xFF2E7D32)),
                ),
                title: const Text(
                  'استيراد نسخة احتياطية من ملف',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'استرجع بياناتك بسهولة عند تغيير الهاتف أو إعادة تثبيت التطبيق',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _importBackup();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(TransactionItem item) async {
    if (item.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المعاملة'),
        content: const Text('هل تريد حذف هذه المعاملة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deleteTransaction(item.id!);
      _loadData();
    }
  }

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return DateFormat('yyyy/MM/dd - hh:mm a').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthNetPositive = currentMonthNet >= 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F7),
      appBar: AppBar(
        title: const Text(
          'الإيرادات والمصروفات',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D8ABC),
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // شريط أزرار التقرير وتصدير Excel والنسخة الاحتياطية مباشرة فوق البانر
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: _UtilityBarButton(
                      label: 'التقرير',
                      icon: Icons.bar_chart_rounded,
                      color: const Color(0xFF0D8ABC),
                      onTap: _openMonthlyReport,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _UtilityBarButton(
                      label: 'Excel',
                      icon: Icons.table_chart_rounded,
                      color: const Color(0xFF1B5E20),
                      onTap: _exportExcel,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _UtilityBarButton(
                      label: 'نسخة احتياطية',
                      icon: Icons.backup_rounded,
                      color: const Color(0xFF37474F),
                      onTap: _showBackupOptions,
                    ),
                  ),
                ],
              ),
            ),
            const DeveloperPromoBanner(),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                children: [
                  // الأولوية القصوى في أعلى الشاشة: تسجيل الدخل أو المنصرف
                  Row(
                    children: [
                      Expanded(
                        child: _PrimaryEntryButton(
                          title: 'تسجيل دخل',
                          icon: Icons.add_circle_rounded,
                          color: const Color(0xFF2E7D32),
                          onTap: () => _openAddScreen('income'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PrimaryEntryButton(
                          title: 'تسجيل منصرف',
                          icon: Icons.remove_circle_rounded,
                          color: const Color(0xFFC62828),
                          onTap: () => _openAddScreen('expense'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // إبراز واضح للرصيد الحالي للشهر
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: monthNetPositive
                            ? const Color(0xFF2E7D32).withValues(alpha: 0.35)
                            : const Color(0xFFC62828).withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_month_rounded,
                                    color: monthNetPositive
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFFC62828),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'رصيد شهر $_currentMonthLabel',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: monthNetPositive
                                      ? Colors.green.withValues(alpha: 0.12)
                                      : Colors.red.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'الشهر الحالي',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: monthNetPositive
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFFC62828),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _numberFormat.format(currentMonthNet),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: monthNetPositive
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFC62828),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _MiniMonthStat(
                                  label: 'دخل الشهر',
                                  value: _numberFormat.format(currentMonthIncome),
                                  color: const Color(0xFF2E7D32),
                                ),
                              ),
                              Container(width: 1, height: 32, color: Colors.grey.shade300),
                              Expanded(
                                child: _MiniMonthStat(
                                  label: 'منصرف الشهر',
                                  value: _numberFormat.format(currentMonthExpense),
                                  color: const Color(0xFFC62828),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ملخص إجمالي الدخل والمنصرف والرصيد الكلي
                  Card(
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SummaryColumn(
                              label: 'إجمالي الدخل',
                              value: _numberFormat.format(totalIncome),
                              valueColor: const Color(0xFF2E7D32),
                            ),
                          ),
                          Container(width: 1, height: 36, color: Colors.grey.shade300),
                          Expanded(
                            child: _SummaryColumn(
                              label: 'إجمالي المنصرف',
                              value: _numberFormat.format(totalExpense),
                              valueColor: const Color(0xFFC62828),
                            ),
                          ),
                          Container(width: 1, height: 36, color: Colors.grey.shade300),
                          Expanded(
                            child: _SummaryColumn(
                              label: 'الرصيد الكلي',
                              value: _numberFormat.format(balance),
                              valueColor: balance >= 0
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFC62828),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Text(
                      'المعاملات الأخيرة',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  if (transactions.isEmpty)
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'لا توجد معاملات مسجلة بعد.\nاضغط على تسجيل دخل أو تسجيل منصرف للبدء.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 14.5),
                          ),
                        ),
                      ),
                    )
                  else
                    ...transactions.map((item) {
                      final isIncome = item.type == 'income';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          onLongPress: () => _confirmDelete(item),
                          leading: CircleAvatar(
                            backgroundColor: isIncome
                                ? Colors.green.withValues(alpha: 0.12)
                                : Colors.red.withValues(alpha: 0.12),
                            child: Icon(
                              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isIncome ? Colors.green.shade700 : Colors.red.shade700,
                            ),
                          ),
                          title: Text(
                            item.note,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            _formatDate(item.createdAt),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            _numberFormat.format(item.amount),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isIncome ? Colors.green.shade700 : Colors.red.shade700,
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

class _PrimaryEntryButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _PrimaryEntryButton({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UtilityBarButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _UtilityBarButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.45)),
        backgroundColor: color.withValues(alpha: 0.05),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMonthStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniMonthStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _SummaryColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: Colors.black54),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
