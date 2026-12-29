import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/transaction.dart';
import '../utils/format.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? transaction;
  const AddTransactionScreen({super.key, this.transaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _db = DatabaseHelper.instance;

  String _type = 'expense';
  String? _category;
  DateTime _date = DateTime.now();
  bool _saving = false;

  static const _expenseCategories = <String>[
    'Makan & Minum',
    'Transportasi',
    'Belanja',
    'Tagihan',
    'Rumah',
    'Kesehatan',
    'Pendidikan',
    'Hiburan',
    'Lainnya',
  ];

  static const _incomeCategories = <String>[
    'Gaji',
    'Bonus',
    'Usaha',
    'Investasi',
    'Hadiah',
    'Lainnya',
  ];

  bool get _isEditing => widget.transaction != null;

  List<String> get _categories =>
      _type == 'income' ? _incomeCategories : _expenseCategories;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    if (tx != null) {
      _type = tx.type;
      _category = tx.category;
      _amountController.text = _formatAmountInput(tx.amount);
      _noteController.text = tx.note;
      _date = tx.date;
    } else {
      _category = _expenseCategories.first;
    }
  }

  String _formatAmountInput(double amount) {
    // show plain number without decimal when possible
    if (amount == amount.roundToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toString();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.text,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  double _parseAmount(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return 0;
    return double.parse(cleaned);
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    setState(() => _saving = true);
    try {
      final amount = _parseAmount(_amountController.text);
      final now = DateTime.now();
      final tx = TransactionModel(
        id: widget.transaction?.id,
        type: _type,
        category: _category!,
        amount: amount,
        note: _noteController.text.trim(),
        date: DateTime(_date.year, _date.month, _date.day),
        createdAt: widget.transaction?.createdAt ?? now,
      );

      if (_isEditing) {
        await _db.updateTransaction(tx);
      } else {
        await _db.insertTransaction(tx);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final tx = widget.transaction;
    if (tx?.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi yang dihapus tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _db.deleteTransaction(tx!.id!);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaksi' : 'Tambah Transaksi'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Hapus',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.expense),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTypeSelector(),
                const SizedBox(height: 18),
                _buildLabel('Nominal'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0',
                    prefixText: 'Rp ',
                    prefixStyle: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  validator: (value) {
                    final amount = _parseAmount(value ?? '');
                    if (amount <= 0) return 'Masukkan nominal yang valid';
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('Kategori'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _categories.contains(_category) ? _category : null,
                  decoration: const InputDecoration(
                    hintText: 'Pilih kategori',
                  ),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Pilih kategori' : null,
                ),
                const SizedBox(height: 18),
                _buildLabel('Tanggal'),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      suffixIcon: Icon(Icons.calendar_month_outlined),
                    ),
                    child: Text(
                      Format.dayDate(_date),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('Catatan (opsional)'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Makan siang di warung',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Transaksi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _typeButton(
              label: 'Pengeluaran',
              value: 'expense',
              color: AppColors.expense,
              bg: AppColors.expenseBg,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _typeButton(
              label: 'Pemasukan',
              value: 'income',
              color: AppColors.income,
              bg: AppColors.incomeBg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeButton({
    required String label,
    required String value,
    required Color color,
    required Color bg,
  }) {
    final selected = _type == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _type = value;
          // reset category if it doesn't belong to the new type
          if (!_categories.contains(_category)) {
            _category = _categories.first;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? bg : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.25) : Colors.transparent,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? color : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
