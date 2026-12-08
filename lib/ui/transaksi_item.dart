import 'package:flutter/material.dart';

import '../model/transaksi.dart';
import '../utils/format_rupiah.dart';

class TransaksiItem extends StatelessWidget {
  const TransaksiItem({
    super.key,
    required this.transaksi,
    this.namaKategori,
    required this.onTap,
  });

  final Transaksi transaksi;
  final String? namaKategori;
  final VoidCallback onTap;

  String _formatTanggal(DateTime tanggal) {
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${tanggal.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isPemasukan =
        transaksi.tipe_transaksi.toLowerCase() == 'pemasukan';
    final warnaTipe = isPemasukan ? Colors.green.shade700 : Colors.red.shade700;
    final kategoriTampil = namaKategori ?? transaksi.nama_kategori;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: warnaTipe.withValues(alpha: 0.12),
          child: Icon(
            isPemasukan ? Icons.arrow_downward : Icons.arrow_upward,
            color: warnaTipe,
          ),
        ),
        title: Text(
          transaksi.judul_transaksi,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('$kategoriTampil • ${_formatTanggal(transaksi.tanggal)}'),
        trailing: Text(
          '${isPemasukan ? '+' : '-'} ${formatRupiah(transaksi.nominal)}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: warnaTipe,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}