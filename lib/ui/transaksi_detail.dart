import 'package:flutter/material.dart';

import '../model/transaksi.dart';
import '../services/database_services.dart';
import '../utils/app_colors.dart';
import '../utils/format_rupiah.dart';
import 'transaksi_update_form.dart';

class TransaksiDetail extends StatefulWidget {
  const TransaksiDetail({
    super.key,
    required this.transaksi,
    this.bisaEdit = true,
  });

  final Transaksi transaksi;
  final bool bisaEdit;

  @override
  State<TransaksiDetail> createState() => _TransaksiDetailState();
}

class _TransaksiDetailState extends State<TransaksiDetail> {
  final DatabaseService _dbService = DatabaseService();
  bool _isDeleting = false;

  String _formatTanggal(DateTime tanggal) {
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${tanggal.year}';
  }

  Future<void> _ubah() async {
    final updated = await Navigator.of(context).push<Transaksi>(
      MaterialPageRoute<Transaksi>(
        builder: (_) => TransaksiUpdateForm(transaksi: widget.transaksi),
      ),
    );
    if (mounted && updated != null) {
      Navigator.pop(context, updated);
    }
  }

  Future<void> _hapus() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text(
          'Transaksi "${widget.transaksi.judul_transaksi}" akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      final targetId =
          widget.transaksi.firebaseId ?? widget.transaksi.id.toString();
      await _dbService.hapusTransaksi(targetId);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus transaksi: $e')));
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Transaksi')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Judul transaksi',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.transaksi.judul_transaksi,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Tipe transaksi',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(widget.transaksi.tipe_transaksi),
                    const SizedBox(height: 16),
                    Text(
                      'Nominal',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(formatRupiah(widget.transaksi.nominal)),
                    const SizedBox(height: 16),
                    Text(
                      'Kategori / Keterangan',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(widget.transaksi.nama_kategori),
                    const SizedBox(height: 16),
                    Text(
                      'Tanggal',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(_formatTanggal(widget.transaksi.tanggal)),
                  ],
                ),
              ),
            ),
            if (widget.bisaEdit) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isDeleting ? null : _ubah,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah'),
              ),
              OutlinedButton.icon(
                onPressed: _isDeleting ? null : _hapus,
                icon: _isDeleting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          color: AppColors.cyanBright,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.delete_outline),
                label: const Text('Hapus'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
