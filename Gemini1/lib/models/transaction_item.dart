class TransactionItem {
  final int? id;
  final String type; // 'income' or 'expense'
  final double amount;
  final String note;
  final String createdAt;

  TransactionItem({
    this.id,
    required this.type,
    required this.amount,
    required this.note,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'note': note,
      'created_at': createdAt,
    };
  }

  /// خريطة نظيفة بدون id للتصدير في ملف النسخة الاحتياطية
  Map<String, dynamic> toBackupMap() {
    return {
      'type': type,
      'amount': amount,
      'note': note,
      'created_at': createdAt,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as int?,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      note: (map['note'] as String?) ?? '',
      createdAt: map['created_at'] as String,
    );
  }
}

class MonthlySummary {
  final String monthKey; // YYYY-MM
  final double income;
  final double expense;

  const MonthlySummary({
    required this.monthKey,
    required this.income,
    required this.expense,
  });

  double get net => income - expense;
}
