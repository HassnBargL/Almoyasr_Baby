import 'package:flutter/material.dart';
import 'db.dart';

class AddScreen extends StatefulWidget {
  final bool isIncome;
  const AddScreen({super.key, required this.isIncome});
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _error;

  Future<void> _save() async {
    final v = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) {
      setState(() => _error = 'أدخل قيمة صحيحة');
      return;
    }
    await DB.insert(Tx(
        isIncome: widget.isIncome, amount: v, note: _note.text.trim(), date: DateTime.now()));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.isIncome ? const Color(0xFF2E7D32) : const Color(0xFFD32F2F);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isIncome ? 'إضافة إيراد' : 'إضافة مصروف'),
        backgroundColor: c,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: _amount,
            autofocus: true,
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
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c),
              onPressed: _save,
              child: const Text('حفظ', style: TextStyle(fontSize: 18)),
            ),
          ),
        ]),
      ),
    );
  }
}
