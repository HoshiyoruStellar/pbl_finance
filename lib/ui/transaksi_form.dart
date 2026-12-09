import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/transaksi.dart';
import '../services/database_services.dart';
import '../utils/app_colors.dart';
import '../utils/kategori_transaksi.dart';

class TransaksiForm extends StatefulWidget {
  const TransaksiForm({super.key});

  @override
  State<TransaksiForm> createState() => _TransaksiFormState();
}

class _TransaksiFormState extends State<TransaksiForm> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _nominalController = TextEditingController();
  final _kategoriController = TextEditingController();
  final _tanggalController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();

  static const List<String> _saranKategori = [...kategoriPengeluaran, 'Gaji'];

  String _tipeTransaksi = 'Pengeluaran';
  DateTime? _tanggal;
  bool _isLoading = false;

  @override
  void dispose() {
    _judulController.dispose();
    _nominalController.dispose();
    _kategoriController.dispose();
    _tanggalController.dispose();
    super.dispose();
  }

  String _formatTanggal(DateTime? tanggal) {
    if (tanggal == null) return '';
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${tanggal.year}';
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _tanggal ?? now,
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
    if (_tanggal == null) return;

    setState(() => _isLoading = true);

    final transaksiBaru = Transaksi(
      id: DateTime.now().microsecondsSinceEpoch,
      judul_transaksi: _judulController.text.trim(),
      nominal: double.parse(_nominalController.text.trim()),
      tipe_transaksi: _tipeTransaksi,
      nama_kategori: _kategoriController.text.trim(),
      tanggal: _tanggal!,
    );

    try {
      await _dbService.tambahTransaksi({
        'id': transaksiBaru.id,
        'judul_transaksi': transaksiBaru.judul_transaksi,
        'nominal': transaksiBaru.nominal,
        'tipe_transaksi': transaksiBaru.tipe_transaksi,
        'nama_kategori': transaksiBaru.nama_kategori,
        'tanggal': transaksiBaru.tanggal.toIso8601String(),
      });

      if (!mounted) return;
      Navigator.pop(context, transaksiBaru);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan transaksi: $e')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Transaksi')),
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
                hintText: 'Contoh: Makanan, Gaji, Transport',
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
              validator: (_) =>
                  _tanggal == null ? 'Tanggal wajib dipilih' : null,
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
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
