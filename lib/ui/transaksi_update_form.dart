import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/transaksi.dart';
import '../services/database_services.dart';
import '../utils/app_colors.dart';

class TransaksiUpdateForm extends StatefulWidget {
  const TransaksiUpdateForm({super.key, required this.transaksi});

  final Transaksi transaksi;

  @override
  State<TransaksiUpdateForm> createState() => _TransaksiUpdateFormState();
}

class _TransaksiUpdateFormState extends State<TransaksiUpdateForm> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _dbService = DatabaseService();

  static const List<String> _saranKategori = [
    'Makanan',
    'Transport',
    'Belanja',
    'Tagihan',
    'Kuliah',
    'Gaji',
  ];

  late final TextEditingController _judulController;
  late final TextEditingController _nominalController;
  late final TextEditingController _kategoriController;
  late final TextEditingController _tanggalController;
  late String _tipeTransaksi;
  late DateTime _tanggal;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _judulController = TextEditingController(
      text: widget.transaksi.judul_transaksi,
    );
    _nominalController = TextEditingController(
      text: widget.transaksi.nominal.toStringAsFixed(0),
    );
    _kategoriController = TextEditingController(
      text: widget.transaksi.nama_kategori,
    );
    _tipeTransaksi = widget.transaksi.tipe_transaksi;
    _tanggal = widget.transaksi.tanggal;
    _tanggalController = TextEditingController(text: _formatTanggal(_tanggal));
  }

  @override
  void dispose() {
    _judulController.dispose();
    _nominalController.dispose();
    _kategoriController.dispose();
    _tanggalController.dispose();
    super.dispose();
  }

  String _formatTanggal(DateTime tanggal) {
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${tanggal.year}';
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 10),
    );
    if (selected != null) {
      setState(() {
        _tanggal = selected;
        _tanggalController.text = _formatTanggal(selected);
      });
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final updatedTransaksi = Transaksi(
      id: widget.transaksi.id,
      firebaseId: widget.transaksi.firebaseId,
      judul_transaksi: _judulController.text.trim(),
      nominal: double.parse(_nominalController.text.trim()),
      tipe_transaksi: _tipeTransaksi,
      nama_kategori: _kategoriController.text.trim(),
      tanggal: _tanggal,
    );

    try {
      final targetId =
          widget.transaksi.firebaseId ?? widget.transaksi.id.toString();

      await _dbService.updateTransaksi(targetId, {
        'id': updatedTransaksi.id,
        'judul_transaksi': updatedTransaksi.judul_transaksi,
        'nominal': updatedTransaksi.nominal,
        'tipe_transaksi': updatedTransaksi.tipe_transaksi,
        'nama_kategori': updatedTransaksi.nama_kategori,
        'tanggal': updatedTransaksi.tanggal.toIso8601String(),
      });

      if (!mounted) return;
      Navigator.pop(context, updatedTransaksi);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui transaksi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Transaksi')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _judulController,
              decoration: const InputDecoration(labelText: 'Judul transaksi'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Judul transaksi wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _tipeTransaksi,
              decoration: const InputDecoration(labelText: 'Tipe transaksi'),
              items: const [
                DropdownMenuItem(
                  value: 'Pengeluaran',
                  child: Text('Pengeluaran'),
                ),
                DropdownMenuItem(value: 'Pemasukan', child: Text('Pemasukan')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _tipeTransaksi = value);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nominalController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: const InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
              ),
              validator: (value) {
                final nominal = double.tryParse(value?.trim() ?? '');
                if (nominal == null || nominal <= 0) {
                  return 'Masukkan nominal yang valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _kategoriController,
              decoration: const InputDecoration(
                labelText: 'Kategori / Keterangan',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Kategori wajib diisi'
                  : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _saranKategori.map((item) {
                return ActionChip(
                  label: Text(item),
                  onPressed: () {
                    setState(() => _kategoriController.text = item);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              readOnly: true,
              controller: _tanggalController,
              decoration: const InputDecoration(
                labelText: 'Tanggal',
                suffixIcon: Icon(Icons.calendar_month_outlined),
              ),
              onTap: _pilihTanggal,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _simpan,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: AppColors.onCyan,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}
