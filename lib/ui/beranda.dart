import 'package:flutter/material.dart';

import '../model/transaksi.dart';
import '../model/user.dart';
import '../services/budget_services.dart';
import '../services/database_services.dart';
import '../utils/app_colors.dart';
import '../utils/format_rupiah.dart';
import '../widget/sidebar.dart';
import 'asisten_ai.dart';
import 'transaksi_detail.dart';
import 'transaksi_item.dart';
import 'transaksi_page.dart';

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final DatabaseService _dbService = DatabaseService();

  List<Transaksi> _transaksi = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final userId = UserSession.currentUserId;
    setState(() => _isLoading = true);
    try {
      await BudgetServices.muatDariDatabase();
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat budget: $e')));
    }
    if (!mounted || UserSession.currentUser?.firebaseId != userId) return;

    try {
      final data = await _dbService.getTransaksi();
      final hasil = data.map((item) {
        return Transaksi(
          id: int.tryParse(item['id']?.toString() ?? '0') ?? 0,
          firebaseId: item['firebaseId']?.toString(),
          judul_transaksi: item['judul_transaksi']?.toString() ?? '',
          nominal: (item['nominal'] as num?)?.toDouble() ?? 0,
          tipe_transaksi: item['tipe_transaksi']?.toString() ?? 'Pengeluaran',
          nama_kategori: item['nama_kategori']?.toString() ?? 'Umum',
          tanggal:
              DateTime.tryParse(item['tanggal']?.toString() ?? '') ??
              DateTime.now(),
        );
      }).toList();

      hasil.sort((a, b) => b.tanggal.compareTo(a.tanggal));

      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      setState(() {
        _transaksi = hasil;
      });
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat data beranda: $e')));
    } finally {
      if (mounted && UserSession.currentUser?.firebaseId == userId) {
        setState(() => _isLoading = false);
      }
    }
  }

  double get _totalPemasukan => _transaksi
      .where((item) => item.tipe_transaksi.toLowerCase() == 'pemasukan')
      .fold(0, (sum, item) => sum + item.nominal);

  double get _totalPengeluaran => _transaksi
      .where((item) => item.tipe_transaksi.toLowerCase() != 'pemasukan')
      .fold(0, (sum, item) => sum + item.nominal);

  double get _totalSaldo =>
      _totalPemasukan -
      _totalPengeluaran -
      BudgetServices.totalBudgetSudahDigunakan;

  Future<void> _bukaAsistenAi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AsistenAiPage()),
    );
    if (mounted) {
      await _loadData();
    }
  }

  Future<void> _bukaDetail(Transaksi transaksi) async {
    await Navigator.of(context).push<Object>(
      MaterialPageRoute<Object>(
        builder: (_) => TransaksiDetail(transaksi: transaksi, bisaEdit: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final transaksiTerbaru = _transaksi.take(5).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      drawer: const Sidebar(currentPage: 'Beranda'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Selamat Datang di DompetAI!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Saldo',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: colorScheme.onSurface),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            formatRupiah(_totalSaldo),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _RingkasanItem(
                                  label: 'Pemasukan',
                                  nominal: _totalPemasukan,
                                  icon: Icons.arrow_downward,
                                  warna: Colors.green.shade700,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _RingkasanItem(
                                  label: 'Pengeluaran',
                                  nominal: _totalPengeluaran,
                                  icon: Icons.arrow_upward,
                                  warna: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _bukaAsistenAi,
                      icon: const Icon(Icons.smart_toy),
                      label: const Text('Tanya Asisten DompetAI'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cyan,
                        foregroundColor: AppColors.onCyan,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Transaksi Terbaru',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => const TransaksiPage(),
                            ),
                          );
                        },
                        child: const Text('Lihat Semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (transaksiTerbaru.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'Belum ada transaksi. Buka menu Transaksi untuk menambahkan.',
                        ),
                      ),
                    )
                  else
                    ...transaksiTerbaru.map(
                      (item) => TransaksiItem(
                        transaksi: item,
                        onTap: () => _bukaDetail(item),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _RingkasanItem extends StatelessWidget {
  const _RingkasanItem({
    required this.label,
    required this.nominal,
    required this.icon,
    required this.warna,
  });

  final String label;
  final double nominal;
  final IconData icon;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: warna.withValues(alpha: 0.15),
          child: Icon(icon, size: 16, color: warna),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                formatRupiah(nominal),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
