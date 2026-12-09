import 'package:flutter/material.dart';

import '../model/transaksi.dart';
import '../model/user.dart';
import '../services/database_services.dart';
import '../widget/sidebar.dart';
import 'transaksi_detail.dart';
import 'transaksi_form.dart';
import 'transaksi_item.dart';

class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  final DatabaseService _dbService = DatabaseService();

  List<Transaksi> _transaksi = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransaksi();
  }

  Future<void> _loadTransaksi() async {
    final userId = UserSession.currentUserId;
    setState(() => _isLoading = true);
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

      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      setState(() {
        _transaksi = hasil;
      });
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat transaksi: $e')));
    } finally {
      if (mounted && UserSession.currentUser?.firebaseId == userId) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _tambahTransaksi() async {
    final transaksi = await Navigator.of(context).push<Transaksi>(
      MaterialPageRoute<Transaksi>(builder: (_) => const TransaksiForm()),
    );
    if (transaksi != null && mounted) {
      await _loadTransaksi();
    }
  }

  Future<void> _bukaDetail(Transaksi transaksi) async {
    final result = await Navigator.of(context).push<Object>(
      MaterialPageRoute<Object>(
        builder: (_) => TransaksiDetail(transaksi: transaksi),
      ),
    );
    if (!mounted) return;

    if (result == true || result is Transaksi) {
      await _loadTransaksi();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi')),
      drawer: const Sidebar(currentPage: 'Transaksi'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTransaksi,
              child: _transaksi.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 200),
                        Center(
                          child: Text(
                            'Belum ada transaksi. Tambahkan transaksi baru.',
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _transaksi.length,
                      itemBuilder: (context, index) {
                        final transaksi = _transaksi[index];
                        return TransaksiItem(
                          transaksi: transaksi,
                          namaKategori: transaksi.nama_kategori,
                          onTap: () => _bukaDetail(transaksi),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambahTransaksi,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Transaksi'),
      ),
    );
  }
}
