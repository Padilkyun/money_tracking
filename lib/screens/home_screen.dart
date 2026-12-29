import 'package:material_ui/material_ui.dart';
import '../db/database_helper.dart';
import '../models/transaction.dart';
import '../utils/format.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';
import 'transactions_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseHelper.instance;
  int _index = 0;
  late String _selectedMonth;
  late Future<_DashboardData> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    _dashboardFuture = _loadDashboard();
  }

  Future<_DashboardData> _loadDashboard() async {
    final summary = await _db.getMonthSummary(_selectedMonth);
    final recent = await _db.getTransactions(month: _selectedMonth, limit: 6);
    final breakdown = await _db.getCategoryBreakdown(_selectedMonth, type: 'expense');
    final months = await _db.getAvailableMonths();
    if (!months.contains(_selectedMonth)) {
      months.insert(0, _selectedMonth);
    }
    return _DashboardData(
      income: summary['income'] ?? 0,
      expense: summary['expense'] ?? 0,
      balance: summary['balance'] ?? 0,
      recent: recent,
      breakdown: breakdown,
      months: months,
    );
  }

  void _refresh() {
    setState(() {
      _dashboardFuture = _loadDashboard();
    });
  }

  Future<void> _openAdd({TransactionModel? tx}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddTransactionScreen(transaction: tx)),
    );
    if (result == true) _refresh();
  }

  Future<void> _openAll() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionsScreen(initialMonth: _selectedMonth),
      ),
    );
    _refresh();
  }

  Future<void> _pickMonth(List<String> months) async {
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
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              for (final m in months)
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
        _dashboardFuture = _loadDashboard();
      });
    }
  }

  String _monthLabel(String ym) {
    final parts = ym.split('-');
    final dt = DateTime(int.parse(parts[0]), int.parse(parts[1]));
    return Format.monthYear(dt);
  }

  void _onNavTap(int i) {
    if (i == 1) {
      _openAdd();
      return;
    }
    if (i == 2) {
      _openAll();
      return;
    }
    setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Keuanganku'),
        actions: [
          IconButton(
            tooltip: 'Daftar transaksi',
            onPressed: _openAll,
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => _refresh(),
          child: FutureBuilder<_DashboardData>(
            future: _dashboardFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ListView(
                  children: [
                    const SizedBox(height: 120),
                    Center(
                      child: Text(
                        'Gagal memuat data.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                );
              }
              final data = snapshot.data!;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  _buildMonthSelector(data.months),
                  const SizedBox(height: 14),
                  _buildBalanceCard(data),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SummaryCard(
                          label: 'Pemasukan',
                          amount: data.income,
                          icon: Icons.south_west_rounded,
                          color: AppColors.income,
                          bgColor: AppColors.incomeBg,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SummaryCard(
                          label: 'Pengeluaran',
                          amount: data.expense,
                          icon: Icons.north_east_rounded,
                          color: AppColors.expense,
                          bgColor: AppColors.expenseBg,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildBreakdownSection(data),
                  const SizedBox(height: 20),
                  _buildRecentHeader(),
                  const SizedBox(height: 10),
                  if (data.recent.isEmpty)
                    _buildEmptyState()
                  else
                    ...data.recent.map(
                      (tx) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TransactionTile(
                          tx: tx,
                          onTap: () => _openAdd(tx: tx),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        tooltip: 'Tambah transaksi',
        child: const Icon(Icons.add_rounded),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onNavTap,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primarySoft,
        elevation: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Tambah',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(List<String> months) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Ringkasan keuangan',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        InkWell(
          onTap: () => _pickMonth(months),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_month_outlined,
                    size: 16, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(
                  _monthLabel(_selectedMonth),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    size: 18, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceCard(_DashboardData data) {
    final isNegative = data.balance < 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo bulan ini',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            Format.rupiah(data.balance),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: isNegative ? AppColors.expense : AppColors.text,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isNegative ? AppColors.expenseBg : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isNegative
                  ? 'Pengeluaran melebihi pemasukan'
                  : 'Keuanganmu terkendali bulan ini',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isNegative ? AppColors.expense : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownSection(_DashboardData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pengeluaran per kategori',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: data.breakdown.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Belum ada pengeluaran di bulan ini.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < data.breakdown.length; i++) ...[
                      _breakdownRow(data.breakdown[i], data.expense),
                      if (i != data.breakdown.length - 1)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _breakdownRow(Map<String, Object?> row, double totalExpense) {
    final category = row['category'] as String;
    final total = (row['total'] as num).toDouble();
    final pct = totalExpense <= 0 ? 0.0 : (total / totalExpense);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                category,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.text,
                ),
              ),
            ),
            Text(
              Format.rupiah(total),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: const Color(0xFFF0F2F5),
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Transaksi terbaru',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ),
        TextButton(
          onPressed: _openAll,
          child: const Text('Lihat semua'),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              size: 44, color: Color(0xFFCBD5D0)),
          SizedBox(height: 12),
          Text(
            'Belum ada transaksi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Catat pemasukan atau pengeluaran pertamamu dengan tombol + di bawah.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _DashboardData {
  final double income;
  final double expense;
  final double balance;
  final List<TransactionModel> recent;
  final List<Map<String, Object?>> breakdown;
  final List<String> months;

  _DashboardData({
    required this.income,
    required this.expense,
    required this.balance,
    required this.recent,
    required this.breakdown,
    required this.months,
  });
}
