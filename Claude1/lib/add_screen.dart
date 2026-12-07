import 'package:flutter/material.dart';
import 'db.dart';

class AddScreen extends StatefulWidget {
  final bool isIncome;
  final Tx? existing; // إذا وُجدت فالشاشة في وضع التعديل
  const AddScreen({super.key, required this.isIncome, this.existing});
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late DateTime _date;
  String? _error;

  bool get _editing => widget.existing != null;

  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(
        text: e == null
            ? ''
            : (e.amount == e.amount.roundToDouble() ? e.amount.toInt().toString() : e.amount.toString()));
    _note = TextEditingController(text: e?.note ?? '');
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) {
      // نحافظ على وقت المعاملة الأصلي حتى لا يتغير ترتيبها داخل اليوم
      setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute, _date.second));
    }
  }

  Future<void> _save() async {
    final v = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) {
      setState(() => _error = 'أدخل قيمة صحيحة');
      return;
    }
    final t = Tx(
        id: widget.existing?.id,
        isIncome: widget.isIncome,
        amount: v,
        note: _note.text.trim(),
        date: _date);
    if (_editing) {
      await DB.update(t);
    } else {
      await DB.insert(t);
    }
    if (mounted) Navigator.pop(context, _date);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المعاملة'),
        content: const Text('هل أنت متأكد من حذف هذه المعاملة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DB.delete(widget.existing!.id!);
      if (mounted) Navigator.pop(context, _date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.isIncome ? const Color(0xFF2E7D32) : const Color(0xFFD32F2F);
    final kind = widget.isIncome ? 'إيراد' : 'مصروف';
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'تعديل $kind' : 'إضافة $kind'),
        backgroundColor: c,
        foregroundColor: Colors.white,
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'حذف',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: _amount,
            autofocus: !_editing,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 22),
            decoration: InputDecoration(
                labelText: 'القيمة', errorText: _error, border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _note,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'ملاحظة', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                  labelText: 'التاريخ',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today)),
              child: Text('${_date.day} ${_months[_date.month - 1]} ${_date.year}',
                  style: const TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c),
              onPressed: _save,
              child: Text(_editing ? 'حفظ التعديل' : 'حفظ', style: const TextStyle(fontSize: 18)),
            ),
          ),
        ]),
      ),
    );
  }
}
