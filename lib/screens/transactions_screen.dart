import 'package:material_ui/material_ui.dart';
import '../db/database_helper.dart';
import '../models/transaction.dart';
import '../utils/format.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  final String? initialMonth;
  const TransactionsScreen({super.key, this.initialMonth});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();

  String _filterType = 'all'; // all | income | expense
  String _selectedMonth = '';
  String _query = '';
  late Future<List<TransactionModel>> _future;
  List<String> _months = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = widget.initialMonth ??
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    _future = _load();
    _loadMonths();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMonths() async {
    final months = await _db.getAvailableMonths();
    if (!months.contains(_selectedMonth)) {
      months.insert(0, _selectedMonth);
    }
    if (mounted) setState(() => _months = months);
  }

  Future<List<TransactionModel>> _load() {
    return _db.getTransactions(
      month: _selectedMonth,
      type: _filterType,
      query: _query,
    );
  }

  void _refresh() {
    setState(() {
      _future = _load();
    });
    _loadMonths();
  }

  Future<void> _openEdit(TransactionModel tx) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddTransactionScreen(transaction: tx)),
    );
    if (result == true) _refresh();
  }

  Future<void> _confirmDelete(TransactionModel tx) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus transaksi?'),
        content: Text(
          '${tx.category} • ${Format.rupiah(tx.amount)}\nTransaksi ini akan dihapus permanen.',
        ),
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
    if (confirm == true && tx.id != null) {
      await _db.deleteTransaction(tx.id!);
      _refresh();
    }
  }

  String _monthLabel(String ym) {
    final parts = ym.split('-');
    final dt = DateTime(int.parse(parts[0]), int.parse(parts[1]));
    return Format.monthYear(dt);
  }

  void _pickMonth() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'Pilih Bulan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              for (final m in _months)
                ListTile(
                  title: Text(_monthLabel(m)),
                  trailing: m == _selectedMonth
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.pop(context, m),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (picked != null && picked != _selectedMonth) {
      setState(() {
        _selectedMonth = picked;
        _future = _load();
      });
    }
  }

  Map<String, List<TransactionModel>> _groupByDate(List<TransactionModel> items) {
    final map = <String, List<TransactionModel>>{};
    for (final tx in items) {
      final key = Format.iso(tx.date);
      map.putIfAbsent(key, () => []).add(tx);
    }
    return map;
  }

  double _sum(List<TransactionModel> items, String type) {
    return items.where((t) => t.type == type).fold(0.0, (s, t) => s + t.amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Pilih bulan',
            onPressed: _months.isEmpty ? null : _pickMonth,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                // Month & search
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _monthLabel(_selectedMonth),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (v) {
                    _query = v;
                    _refresh();
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari catatan atau kategori...',
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.textMuted),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              _query = '';
                              _refresh();
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                _buildFilterChips(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<TransactionModel>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal memuat data: ${snapshot.error}'),
                  );
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return _buildEmpty();
                }
                return _buildList(items);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    Widget chip(String label, String value) {
      final selected = _filterType == value;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() {
            _filterType = value;
            _future = _load();
          });
        },
        selectedColor: AppColors.primarySoft,
        labelStyle: TextStyle(
          color: selected ? AppColors.primary : AppColors.textMuted,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: selected ? AppColors.primary.withValues(alpha: 0.3) : AppColors.border,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        showCheckmark: false,
      );
    }

    return Row(
      children: [
        chip('Semua', 'all'),
        const SizedBox(width: 8),
        chip('Pemasukan', 'income'),
        const SizedBox(width: 8),
        chip('Pengeluaran', 'expense'),
      ],
    );
  }

  Widget _buildEmpty() {
    return ListView(
      children: const [
        SizedBox(height: 80),
        Icon(Icons.search_off_rounded, size: 48, color: Color(0xFFCBD5D0)),
        SizedBox(height: 12),
        Center(
          child: Text(
            'Tidak ada transaksi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ),
        SizedBox(height: 6),
        Center(
          child: Text(
            'Coba ubah filter atau bulan yang dipilih.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildList(List<TransactionModel> items) {
    final grouped = _groupByDate(items);
    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    final totalIncome = _sum(items, 'income');
    final totalExpense = _sum(items, 'expense');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _buildTotals(totalIncome, totalExpense),
        const SizedBox(height: 12),
        for (final key in keys) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text(
              Format.dayDate(DateTime.parse(key)),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          for (final tx in grouped[key]!)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Dismissible(
                key: ValueKey(tx.id ?? '${tx.createdAt.millisecondsSinceEpoch}-${tx.note}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: AppColors.expenseBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.expense),
                ),
                confirmDismiss: (_) async {
                  await _confirmDelete(tx);
                  return false; // we handle deletion ourselves
                },
                child: TransactionTile(
                  tx: tx,
                  onTap: () => _openEdit(tx),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildTotals(double income, double expense) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _totalItem('Masuk', income, AppColors.income),
          ),
          Container(width: 1, height: 36, color: AppColors.border),
          Expanded(
            child: _totalItem('Keluar', expense, AppColors.expense),
          ),
          Container(width: 1, height: 36, color: AppColors.border),
          Expanded(
            child: _totalItem('Selisih', income - expense,
                (income - expense) >= 0 ? AppColors.primary : AppColors.expense),
          ),
        ],
      ),
    );
  }

  Widget _totalItem(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Text(
            Format.rupiahCompact(value),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
