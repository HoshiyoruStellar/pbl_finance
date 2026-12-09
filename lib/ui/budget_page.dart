import 'package:flutter/material.dart';

import '../models/budget_model.dart';
import '../services/budget_services.dart';
import '../utils/app_colors.dart';
import '../utils/format_rupiah.dart';
import '../utils/kategori_transaksi.dart';
import '../widget/sidebar.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _muatBudget();
  }

  Color _warnaStatus(double persentase) {
    if (persentase >= 1.0) return Colors.red;
    if (persentase >= 0.75) return Colors.orange;
    return Colors.green;
  }

  String _labelStatus(double persentase) {
    if (persentase > 1.0) return 'Overbudget';
    if (persentase >= 1.0) return 'Batas Tercapai';
    if (persentase >= 0.75) return 'Hampir Habis';
    return 'Aman';
  }

  Future<void> _muatBudget() async {
    try {
      await BudgetServices.muatDariDatabase();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat budget: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sinkronisasiBudget() async {
    try {
      await BudgetServices.sinkronisasiBudget();
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyinkronkan budget: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _ubahStatusBudget(BudgetModel budget, bool status) async {
    if (budget.sudahDigunakan == status) return;

    try {
      await BudgetServices.ubahStatusDigunakan(budget.id, status);
      if (!mounted) return;
      setState(() {});
      _tampilkanKonfirmasiStatus(budget.kategori, status, budget.batasNominal);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status budget: $e')),
      );
    }
  }

  Future<void> _hapusBudget(BudgetModel budget) async {
    try {
      await BudgetServices.hapusBudget(budget.id);
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus budget: $e')));
    }
  }

  void _tampilkanKonfirmasiStatus(
    String kategori,
    bool status,
    double batasNominal,
  ) {
    final perubahanSaldo = status ? 'berkurang' : 'bertambah';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Anggaran $kategori ditandai ${status ? 'sudah' : 'belum'} digunakan, '
          'saldo $perubahanSaldo ${formatRupiah(batasNominal)}',
        ),
      ),
    );
  }

  Future<void> _bukaFormBudget({BudgetModel? budgetEdit}) async {
    final opsiKategori = [...kategoriPengeluaran];
    if (budgetEdit != null && !opsiKategori.contains(budgetEdit.kategori)) {
      opsiKategori.add(budgetEdit.kategori);
    }
    String kategoriTerpilih = budgetEdit?.kategori ?? opsiKategori.first;
    var statusDigunakan = budgetEdit?.sudahDigunakan ?? false;

    final nominalController = TextEditingController(
      text: budgetEdit != null
          ? budgetEdit.batasNominal.toStringAsFixed(0)
          : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    budgetEdit == null
                        ? 'Atur Budget Kategori'
                        : 'Edit Budget ${budgetEdit.kategori}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: kategoriTerpilih,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Pengeluaran',
                      border: OutlineInputBorder(),
                    ),
                    items: opsiKategori.map((kat) {
                      return DropdownMenuItem(value: kat, child: Text(kat));
                    }).toList(),
                    onChanged: budgetEdit != null
                        ? null
                        : (val) {
                            if (val != null) {
                              setModalState(() => kategoriTerpilih = val);
                            }
                          },
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      statusDigunakan ? 'Sudah Digunakan' : 'Belum Digunakan',
                    ),
                    subtitle: const Text(
                      'Status digunakan mengurangi saldo sebesar batas anggaran.',
                    ),
                    value: statusDigunakan,
                    onChanged: (value) {
                      setModalState(() => statusDigunakan = value);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nominalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Batas Anggaran Bulanan (Rp)',
                      hintText: 'Contoh: 1000000',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final nominal = double.tryParse(
                          nominalController.text.trim(),
                        );
                        if (nominal == null ||
                            !nominal.isFinite ||
                            nominal <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Masukkan nominal budget yang valid',
                              ),
                            ),
                          );
                          return;
                        }

                        try {
                          await BudgetServices.simpanBudget(
                            kategori: kategoriTerpilih,
                            batasNominal: nominal,
                            sudahDigunakan: statusDigunakan,
                          );
                          if (!mounted || !context.mounted) return;
                          Navigator.pop(context);
                          if ((budgetEdit?.sudahDigunakan ?? false) !=
                              statusDigunakan) {
                            final nominalPerubahanSaldo = statusDigunakan
                                ? nominal
                                : budgetEdit?.batasNominal ?? nominal;
                            _tampilkanKonfirmasiStatus(
                              kategoriTerpilih,
                              statusDigunakan,
                              nominalPerubahanSaldo,
                            );
                          }
                          await _sinkronisasiBudget();
                        } catch (e) {
                          if (!mounted || !context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal menyimpan budget: $e'),
                            ),
                          );
                        }
                      },
                      child: const Text('Simpan Budget'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    nominalController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daftar = BudgetServices.daftarBudget;
    final totalAnggaran = BudgetServices.totalAnggaran;
    final totalTerpakai = BudgetServices.totalTerpakai;
    final totalSisa = BudgetServices.totalSisa;

    return Scaffold(
      appBar: AppBar(title: const Text('Budget Management')),
      drawer: const Sidebar(currentPage: 'Budget'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaFormBudget(),
        icon: const Icon(Icons.add),
        label: const Text('Atur Budget'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muatBudget,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ringkasan Anggaran Bulan Ini',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _infoKolom(
                                'Total Budget',
                                formatRupiah(totalAnggaran),
                              ),
                              _infoKolom(
                                'Terpakai',
                                formatRupiah(totalTerpakai),
                              ),
                              _infoKolom(
                                totalSisa >= 0 ? 'Sisa Kuota' : 'Melebihi',
                                formatRupiah(totalSisa.abs()),
                                warna: totalSisa >= 0
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Anggaran per Kategori',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (daftar.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          'Belum ada budget.\nTekan tombol "Atur Budget" untuk mulai membatasi pengeluaran.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...daftar.map((item) {
                      final warnaProgress = _warnaStatus(item.persentase);
                      final warnaBadge = item.sudahDigunakan
                          ? AppColors.onCyan
                          : warnaProgress;
                      final warnaLatarBadge = item.sudahDigunakan
                          ? AppColors.cyanLight
                          : warnaProgress.withValues(alpha: 0.14);
                      final progressValue = item.persentase.clamp(0.0, 1.0);
                      final persenTeks = (item.persentase * 100)
                          .toStringAsFixed(0);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.kategori,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: warnaLatarBadge,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${item.sudahDigunakan ? 'Sudah Digunakan' : _labelStatus(item.persentase)} ($persenTeks%)',
                                      style: TextStyle(
                                        color: warnaBadge,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (aksi) async {
                                      if (aksi == 'edit') {
                                        await _bukaFormBudget(budgetEdit: item);
                                      } else if (aksi == 'hapus') {
                                        await _hapusBudget(item);
                                      }
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit Batas'),
                                      ),
                                      PopupMenuItem(
                                        value: 'hapus',
                                        child: Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  item.sudahDigunakan
                                      ? 'Sudah Digunakan'
                                      : 'Belum Digunakan',
                                ),
                                value: item.sudahDigunakan,
                                onChanged: (status) =>
                                    _ubahStatusBudget(item, status),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progressValue,
                                  minHeight: 10,
                                  backgroundColor: Colors.grey.shade200,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    warnaProgress,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Terpakai: ${formatRupiah(item.nominalTerpakaiTampilan)}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    'Batas: ${formatRupiah(item.batasNominal)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.isOverbudget
                                    ? 'Melebihi batas sebesar ${formatRupiah(item.sisa.abs())}'
                                    : 'Sisa budget: ${formatRupiah(item.sisa)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: item.isOverbudget
                                      ? Colors.red
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }

  Widget _infoKolom(String label, String nilai, {Color? warna}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          nilai,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: warna,
          ),
        ),
      ],
    );
  }
}
