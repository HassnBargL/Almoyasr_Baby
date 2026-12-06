import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/transaction_item.dart';

class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  List<MonthlySummary> _months = [];
  bool _isLoading = true;

  final NumberFormat _numFmt = NumberFormat('#,##0.##');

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

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getMonthlySummaries();
    setState(() {
      _months = data;
      _isLoading = false;
    });
  }

  String _formatMonthName(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length == 2) {
      final year = parts[0];
      final monthNum = int.tryParse(parts[1]);
      if (monthNum != null && monthNum >= 1 && monthNum <= 12) {
        return '${_arabicMonths[monthNum - 1]} $year';
      }
    }
    return monthKey;
  }

  @override
  Widget build(BuildContext context) {
    final count = _months.length;
    final avgIncome = count == 0
        ? 0.0
        : _months.fold<double>(0, (sum, m) => sum + m.income) / count;
    final avgExpense = count == 0
        ? 0.0
        : _months.fold<double>(0, (sum, m) => sum + m.expense) / count;
    final avgNet = count == 0
        ? 0.0
        : _months.fold<double>(0, (sum, m) => sum + m.net) / count;

    MonthlySummary? maxMonth;
    MonthlySummary? minMonth;
    if (_months.isNotEmpty) {
      maxMonth = _months.reduce((a, b) => a.net >= b.net ? a : b);
      minMonth = _months.reduce((a, b) => a.net <= b.net ? a : b);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F7),
      appBar: AppBar(
        title: const Text(
          'التقرير الشهري الشامل',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D8ABC),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _months.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'لا توجد بيانات شهرية لعرضها بعد.\nأضف إيرادات أو مصروفات من الشاشة الرئيسية أولاً.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calculate_outlined, color: Color(0xFF0D8ABC)),
                                const SizedBox(width: 8),
                                Text(
                                  'المتوسط الشهري ($count ${count == 1 ? 'شهر' : 'أشهر'})',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatTile(
                                    label: 'متوسط الإيرادات',
                                    value: _numFmt.format(avgIncome),
                                    color: const Color(0xFF2E7D32),
                                  ),
                                ),
                                Container(width: 1, height: 38, color: Colors.grey.shade300),
                                Expanded(
                                  child: _StatTile(
                                    label: 'متوسط المصروفات',
                                    value: _numFmt.format(avgExpense),
                                    color: const Color(0xFFC62828),
                                  ),
                                ),
                                Container(width: 1, height: 38, color: Colors.grey.shade300),
                                Expanded(
                                  child: _StatTile(
                                    label: 'متوسط الصافي',
                                    value: _numFmt.format(avgNet),
                                    color: avgNet >= 0
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFFC62828),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (maxMonth != null && minMonth != null)
                      Row(
                        children: [
                          Expanded(
                            child: _ExtremeMonthCard(
                              title: 'أكبر شهر (صافي)',
                              monthName: _formatMonthName(maxMonth.monthKey),
                              netValue: _numFmt.format(maxMonth.net),
                              incomeValue: _numFmt.format(maxMonth.income),
                              expenseValue: _numFmt.format(maxMonth.expense),
                              icon: Icons.trending_up_rounded,
                              accentColor: const Color(0xFF2E7D32),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ExtremeMonthCard(
                              title: 'أصغر شهر (صافي)',
                              monthName: _formatMonthName(minMonth.monthKey),
                              netValue: _numFmt.format(minMonth.net),
                              incomeValue: _numFmt.format(minMonth.income),
                              expenseValue: _numFmt.format(minMonth.expense),
                              icon: Icons.trending_down_rounded,
                              accentColor: const Color(0xFFC62828),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: Text(
                        'تفصيل إجمالي كل شهر',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 12,
                            ),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0D8ABC),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'الشهر',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'الإيرادات',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'المصروفات',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'الصافي',
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...List.generate(_months.length, (index) {
                            final m = _months[index];
                            final isEven = index % 2 == 0;
                            return Container(
                              color: isEven ? Colors.white : const Color(0xFFF8FAFC),
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      _formatMonthName(m.monthKey),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      _numFmt.format(m.income),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFF2E7D32),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      _numFmt.format(m.expense),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFC62828),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      _numFmt.format(m.net),
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                        color: m.net >= 0
                                            ? const Color(0xFF2E7D32)
                                            : const Color(0xFFC62828),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile({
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
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 5),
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

class _ExtremeMonthCard extends StatelessWidget {
  final String title;
  final String monthName;
  final String netValue;
  final String incomeValue;
  final String expenseValue;
  final IconData icon;
  final Color accentColor;

  const _ExtremeMonthCard({
    required this.title,
    required this.monthName,
    required this.netValue,
    required this.incomeValue,
    required this.expenseValue,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 20),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              monthName,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'الصافي: $netValue',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'إيراد: $incomeValue | مصروف: $expenseValue',
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
