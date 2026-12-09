import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../model/transaksi.dart';
import '../model/user.dart';
import '../models/budget_model.dart';
import '../services/budget_services.dart';
import '../services/database_services.dart';
import '../utils/app_colors.dart';
import '../utils/format_rupiah.dart';
import '../widget/sidebar.dart';

enum _PeriodeStatistik { mingguIni, bulanIni, semuaWaktu }

class StatistikPage extends StatefulWidget {
  const StatistikPage({super.key});

  @override
  State<StatistikPage> createState() => _StatistikPageState();
}

class _StatistikPageState extends State<StatistikPage> {
  static const _warnaKategori = [
    AppColors.cyan,
    Color(0xFFF08A24),
    Color(0xFF5167D8),
    Color(0xFFCB4E72),
    Color(0xFF8A5BB7),
    AppColors.cyanBright,
    Color(0xFF607D8B),
    Color(0xFFB05D32),
  ];

  final DatabaseService _databaseService = DatabaseService();
  List<Transaksi> _transaksi = [];
  _PeriodeStatistik _periode = _PeriodeStatistik.bulanIni;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muatTransaksi();
  }

  Future<void> _muatTransaksi() async {
    final userId = UserSession.currentUserId;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final transaksiFuture = _databaseService.getTransaksi();
      final budgetFuture = BudgetServices.muatDariDatabase();
      await Future.wait<void>([
        transaksiFuture.then<void>((_) {}),
        budgetFuture,
      ]);
      final data = await transaksiFuture;
      final transaksi = data.map(_buatTransaksi).toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      setState(() => _transaksi = transaksi);
    } catch (error) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      setState(() => _error = 'Gagal memuat statistik: $error');
    } finally {
      if (mounted && UserSession.currentUser?.firebaseId == userId) {
        setState(() => _isLoading = false);
      }
    }
  }

  Transaksi _buatTransaksi(Map<String, dynamic> item) {
    final nominal = item['nominal'];
    final tanggal = item['tanggal']?.toString() ?? '';
    return Transaksi(
      id: int.tryParse(item['id']?.toString() ?? '0') ?? 0,
      firebaseId: item['firebaseId']?.toString(),
      judul_transaksi: item['judul_transaksi']?.toString() ?? '',
      nominal: switch (nominal) {
        num nilai => nilai.toDouble(),
        String nilai => double.tryParse(nilai) ?? 0,
        _ => 0,
      },
      tipe_transaksi: item['tipe_transaksi']?.toString() ?? 'Pengeluaran',
      nama_kategori: item['nama_kategori']?.toString() ?? 'Lainnya',
      tanggal: DateTime.tryParse(tanggal) ?? DateTime.now(),
    );
  }

  List<Transaksi> get _transaksiTerfilter {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final besok = hariIni.add(const Duration(days: 1));
    late final DateTime mulai;

    switch (_periode) {
      case _PeriodeStatistik.mingguIni:
        mulai = hariIni.subtract(Duration(days: hariIni.weekday - 1));
      case _PeriodeStatistik.bulanIni:
        mulai = DateTime(now.year, now.month);
      case _PeriodeStatistik.semuaWaktu:
        return _transaksi;
    }

    return _transaksi.where((item) {
      return !item.tanggal.isBefore(mulai) && item.tanggal.isBefore(besok);
    }).toList();
  }

  bool _adalahPemasukan(Transaksi transaksi) =>
      transaksi.tipe_transaksi.trim().toLowerCase() == 'pemasukan';

  double get _totalPemasukan => _transaksiTerfilter
      .where(_adalahPemasukan)
      .fold<double>(0, (total, transaksi) => total + transaksi.nominal);

  double get _totalPengeluaran =>
      _transaksiTerfilter
          .where((transaksi) => !_adalahPemasukan(transaksi))
          .fold<double>(0, (total, transaksi) => total + transaksi.nominal) +
      _budgetTerpakaiTambahan.fold(
        0.0,
        (total, budget) => total + budget.batasNominal,
      );

  double get _selisihBersih => _totalPemasukan - _totalPengeluaran;

  double get _rasioTabungan =>
      _totalPemasukan > 0 ? _selisihBersih / _totalPemasukan * 100 : 0;

  Map<String, double> get _pengeluaranPerKategori {
    final jumlahPerKategori = <String, double>{};
    final namaKategori = <String, String>{};
    for (final transaksi in _transaksiTerfilter) {
      if (_adalahPemasukan(transaksi) || transaksi.nominal <= 0) continue;
      final kategori = _kategoriTransaksi(transaksi);
      final kunci = _normalisasiKategori(kategori);
      namaKategori.putIfAbsent(kunci, () => kategori);
      jumlahPerKategori[kunci] =
          (jumlahPerKategori[kunci] ?? 0) + transaksi.nominal;
    }
    for (final budget in _budgetTerpakaiTambahan) {
      final kunci = _normalisasiKategori(budget.kategori);
      namaKategori.putIfAbsent(kunci, () => budget.kategori);
      jumlahPerKategori[kunci] =
          (jumlahPerKategori[kunci] ?? 0) + budget.batasNominal;
    }
    return {
      for (final entry in jumlahPerKategori.entries)
        namaKategori[entry.key]!: entry.value,
    };
  }

  List<BudgetModel> get _budgetTerpakaiTambahan {
    final transaksiPengeluaran = _transaksiTerfilter
        .where((transaksi) => !_adalahPemasukan(transaksi))
        .toList();
    return BudgetServices.daftarBudget.where((budget) {
      if (!budget.sudahDigunakan || budget.batasNominal <= 0) return false;
      return !transaksiPengeluaran.any((transaksi) {
        return _normalisasiKategori(_kategoriTransaksi(transaksi)) ==
                _normalisasiKategori(budget.kategori) &&
            transaksi.nominal == budget.batasNominal;
      });
    }).toList();
  }

  Set<String> get _kategoriBudgetDigunakan => BudgetServices.daftarBudget
      .where((budget) => budget.sudahDigunakan)
      .map((budget) => _normalisasiKategori(budget.kategori))
      .toSet();

  String _normalisasiKategori(String kategori) => kategori.trim().toLowerCase();

  String _kategoriTransaksi(Transaksi transaksi) {
    final kategori = transaksi.nama_kategori.trim();
    return kategori.isEmpty ? 'Lainnya' : kategori;
  }

  bool get _adaDataStatistik =>
      _transaksiTerfilter.isNotEmpty || _budgetTerpakaiTambahan.isNotEmpty;

  double get _totalBudgetTerpakai => BudgetServices.totalTerpakai;

  double get _totalBatasBudget => BudgetServices.totalAnggaran;

  double get _progresRealisasiBudget {
    if (_totalBatasBudget <= 0) return 0;
    return (_totalBudgetTerpakai / _totalBatasBudget).clamp(0.0, 1.0);
  }

  MapEntry<String, double>? get _kategoriTerbesar {
    final kategori = _pengeluaranPerKategori.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return kategori.isEmpty ? null : kategori.first;
  }

  int get _jumlahHariPeriode {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    switch (_periode) {
      case _PeriodeStatistik.mingguIni:
        return hariIni.weekday;
      case _PeriodeStatistik.bulanIni:
        return hariIni.day;
      case _PeriodeStatistik.semuaWaktu:
        if (_transaksiTerfilter.isEmpty) {
          return _budgetTerpakaiTambahan.isEmpty ? 0 : 1;
        }
        final tanggal =
            _transaksiTerfilter
                .map(
                  (item) => DateTime(
                    item.tanggal.year,
                    item.tanggal.month,
                    item.tanggal.day,
                  ),
                )
                .toList()
              ..sort();
        return tanggal.last.difference(tanggal.first).inDays + 1;
    }
  }

  double get _rataRataPengeluaranHarian {
    final hari = _jumlahHariPeriode;
    return hari > 0 ? _totalPengeluaran / hari : 0;
  }

  Color get _warnaSelisih =>
      _selisihBersih >= 0 ? AppColors.onCyan : Colors.red.shade700;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik Keuangan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _isLoading ? null : _muatTransaksi,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      drawer: const Sidebar(currentPage: 'Statistik'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildErrorState()
          : RefreshIndicator(
              onRefresh: _muatTransaksi,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _buildFilter(),
                  const SizedBox(height: 16),
                  _buildRingkasan(),
                  const SizedBox(height: 20),
                  if (!_adaDataStatistik) ...[
                    _buildEmptyState(warna),
                    const SizedBox(height: 16),
                    _buildRealisasiAnggaran(),
                  ] else ...[
                    _buildDonutChart(warna),
                    const SizedBox(height: 16),
                    _buildRealisasiAnggaran(),
                    const SizedBox(height: 16),
                    _buildBarChart(),
                    const SizedBox(height: 16),
                    _buildSorotan(),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildFilter() {
    const pilihan = [
      (_PeriodeStatistik.mingguIni, 'Minggu Ini'),
      (_PeriodeStatistik.bulanIni, 'Bulan Ini'),
      (_PeriodeStatistik.semuaWaktu, 'Semua Waktu'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: pilihan.map((pilihan) {
        return ChoiceChip(
          label: Text(pilihan.$2),
          selected: _periode == pilihan.$1,
          selectedColor: AppColors.cyanLight,
          labelStyle: TextStyle(
            color: _periode == pilihan.$1
                ? AppColors.onCyan
                : Theme.of(context).colorScheme.onSurface,
          ),
          onSelected: (_) => setState(() => _periode = pilihan.$1),
        );
      }).toList(),
    );
  }

  Widget _buildRingkasan() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _kartuRingkasan(
              'Total Pemasukan',
              formatRupiah(_totalPemasukan),
              Icons.south_west_rounded,
              AppColors.onCyan,
              lebar,
            ),
            _kartuRingkasan(
              'Total Pengeluaran',
              formatRupiah(_totalPengeluaran),
              Icons.north_east_rounded,
              Colors.red.shade700,
              lebar,
            ),
            _kartuRingkasan(
              'Selisih Bersih',
              formatRupiah(_selisihBersih),
              Icons.account_balance_wallet_outlined,
              _warnaSelisih,
              lebar,
            ),
            _kartuRingkasan(
              'Rasio Tabungan',
              '${_rasioTabungan.toStringAsFixed(1)}%',
              Icons.savings_outlined,
              _warnaSelisih,
              lebar,
            ),
          ],
        );
      },
    );
  }

  Widget _kartuRingkasan(
    String judul,
    String nilai,
    IconData ikon,
    Color warna,
    double lebar,
  ) {
    return SizedBox(
      width: lebar,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ikon, color: warna),
              const SizedBox(height: 10),
              Text(judul, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                nilai,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: warna, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDonutChart(ColorScheme warna) {
    final data = _pengeluaranPerKategori.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = data.fold<double>(0, (sum, item) => sum + item.value);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengeluaran per Kategori',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (data.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text('Belum ada pengeluaran pada periode ini.'),
                ),
              )
            else ...[
              SizedBox(
                height: 210,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sections: [
                          for (var index = 0; index < data.length; index++)
                            PieChartSectionData(
                              value: data[index].value,
                              color:
                                  _warnaKategori[index % _warnaKategori.length],
                              title: '',
                              radius: 34,
                              showTitle: false,
                            ),
                        ],
                        centerSpaceRadius: 58,
                        sectionsSpace: 2,
                        startDegreeOffset: -90,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          formatRupiah(total),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (var index = 0; index < data.length; index++)
                _buildLegendaKategori(data[index], index, total, warna),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLegendaKategori(
    MapEntry<String, double> item,
    int index,
    double total,
    ColorScheme warna,
  ) {
    final persentase = total > 0 ? item.value / total * 100 : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: _warnaKategori[index % _warnaKategori.length],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    item.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                if (_kategoriBudgetDigunakan.contains(
                  _normalisasiKategori(item.key),
                )) ...[
                  const SizedBox(width: 6),
                  Text(
                    'Budget',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: warna.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            '${persentase.toStringAsFixed(1)}%',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: warna.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Text(
            formatRupiah(item.value),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildRealisasiAnggaran() {
    final batasKosong = _totalBatasBudget <= 0;
    final melewatiBatas =
        !batasKosong && _totalBudgetTerpakai > _totalBatasBudget;
    final warna = melewatiBatas ? Colors.red.shade700 : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Realisasi Anggaran',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Terpakai',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Flexible(
                  child: Text(
                    '${formatRupiah(_totalBudgetTerpakai)} / ${formatRupiah(_totalBatasBudget)}',
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: warna, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: _progresRealisasiBudget,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: warna,
            ),
            if (batasKosong) ...[
              const SizedBox(height: 8),
              Text(
                'Belum ada batas anggaran yang diatur.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    final nilaiTertinggi = math.max(_totalPemasukan, _totalPengeluaran);
    final maxY = nilaiTertinggi > 0 ? nilaiTertinggi * 1.25 : 1.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Arus Kas',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 240,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: maxY,
                  alignment: BarChartAlignment.spaceAround,
                  barGroups: [
                    _barGroup(0, _totalPemasukan, AppColors.cyan),
                    _barGroup(1, _totalPengeluaran, Colors.red.shade600),
                  ],
                  gridData: const FlGridData(
                    show: true,
                    drawVerticalLine: false,
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 72,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            formatRupiah(value),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            value.round() == 0 ? 'Pemasukan' : 'Pengeluaran',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final label = group.x == 0
                            ? 'Pemasukan'
                            : 'Pengeluaran';
                        return BarTooltipItem(
                          '$label\n${formatRupiah(rod.toY)}',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                duration: const Duration(milliseconds: 250),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendaArusKas('Pemasukan', AppColors.cyan),
                const SizedBox(width: 20),
                _buildLegendaArusKas('Pengeluaran', Colors.red.shade600),
              ],
            ),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _barGroup(int x, double nilai, Color warna) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: math.max(0, nilai),
          color: warna,
          width: 34,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }

  Widget _buildLegendaArusKas(String judul, Color warna) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(judul, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildSorotan() {
    final terbesar = _kategoriTerbesar;
    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _kartuSorotan(
              'Pengeluaran Terbesar',
              terbesar?.key ?? 'Belum ada',
              terbesar == null ? '-' : formatRupiah(terbesar.value),
              Icons.category_outlined,
              lebar,
            ),
            _kartuSorotan(
              'Rata-rata Harian',
              formatRupiah(_rataRataPengeluaranHarian),
              'Pengeluaran per hari pada periode ini',
              Icons.calendar_today_outlined,
              lebar,
            ),
          ],
        );
      },
    );
  }

  Widget _kartuSorotan(
    String judul,
    String utama,
    String detail,
    IconData ikon,
    double lebar,
  ) {
    return SizedBox(
      width: lebar,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ikon, color: AppColors.cyanBright),
              const SizedBox(height: 10),
              Text(judul, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 5),
              Text(
                utama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme warna) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            Icon(
              Icons.insert_chart_outlined_rounded,
              size: 52,
              color: warna.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada transaksi pada periode ini',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih periode lain atau tambahkan transaksi untuk melihat statistik.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _muatTransaksi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
