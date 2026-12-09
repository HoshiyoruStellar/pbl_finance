import '../model/transaksi.dart';
import '../model/user.dart';
import '../models/budget_model.dart';
import 'database_services.dart';
import '../utils/format_rupiah.dart';

class BudgetServices {
  static final List<BudgetModel> daftarBudget = [];
  static final DatabaseService _databaseService = DatabaseService();

  static void clearCache() {
    daftarBudget.clear();
  }

  static Future<void> muatDariDatabase() async {
    final userId = UserSession.currentUserId;
    final data = await _databaseService.getBudgets();
    if (UserSession.currentUser?.firebaseId != userId) return;
    daftarBudget
      ..clear()
      ..addAll(data.map(BudgetModel.fromMap));
    await _sinkronisasiBudgetUntuk(userId);
  }

  static Future<void> sinkronisasiBudget() async {
    await _sinkronisasiBudgetUntuk(UserSession.currentUserId);
  }

  static Future<void> _sinkronisasiBudgetUntuk(String userId) async {
    final data = await _databaseService.getTransaksi();
    if (UserSession.currentUser?.firebaseId != userId) return;
    final now = DateTime.now();
    final transaksiBulanIni = data
        .map((item) {
          return Transaksi(
            id: int.tryParse(item['id']?.toString() ?? '0') ?? 0,
            firebaseId: item['firebaseId']?.toString(),
            judul_transaksi: item['judul_transaksi']?.toString() ?? '',
            nominal: (item['nominal'] as num?)?.toDouble() ?? 0,
            tipe_transaksi: item['tipe_transaksi']?.toString() ?? 'Pengeluaran',
            nama_kategori: item['nama_kategori']?.toString() ?? 'Umum',
            tanggal:
                DateTime.tryParse(item['tanggal']?.toString() ?? '') ??
                DateTime(0),
          );
        })
        .where((transaksi) {
          return transaksi.tipe_transaksi.trim().toLowerCase() ==
                  'pengeluaran' &&
              transaksi.tanggal.year == now.year &&
              transaksi.tanggal.month == now.month;
        });

    final pengeluaranPerKategori = <String, double>{};
    for (final transaksi in transaksiBulanIni) {
      final kategori = transaksi.nama_kategori.trim().toLowerCase();
      pengeluaranPerKategori[kategori] =
          (pengeluaranPerKategori[kategori] ?? 0) + transaksi.nominal;
    }

    for (var index = 0; index < daftarBudget.length; index++) {
      if (UserSession.currentUser?.firebaseId != userId) return;
      final budget = daftarBudget[index];
      final updated = budget.copyWith(
        terpakai:
            pengeluaranPerKategori[budget.kategori.trim().toLowerCase()] ?? 0,
      );
      if (updated.terpakai == budget.terpakai) continue;

      await _databaseService.simpanBudget(updated.id, updated.toMap());
      if (UserSession.currentUser?.firebaseId != userId) return;
      daftarBudget[index] = updated;
    }
  }

  static double get totalAnggaran =>
      daftarBudget.fold(0, (sum, item) => sum + item.batasNominal);

  static double get totalTerpakai =>
      daftarBudget.fold(0, (sum, item) => sum + item.nominalTerpakaiTampilan);

  static double get totalSisa => totalAnggaran - totalTerpakai;

  static double get totalBudgetSudahDigunakan => daftarBudget
      .where((budget) => budget.sudahDigunakan)
      .fold(0, (total, budget) => total + budget.batasNominal);

  static Future<void> ubahStatusDigunakan(String id, bool status) async {
    final userId = UserSession.currentUserId;
    final index = daftarBudget.indexWhere((budget) => budget.id == id);
    if (index == -1) {
      throw StateError('Budget dengan ID $id tidak ditemukan');
    }

    final updated = daftarBudget[index].copyWith(sudahDigunakan: status);
    await _databaseService.simpanBudget(updated.id, updated.toMap());
    if (UserSession.currentUser?.firebaseId != userId) return;
    daftarBudget[index] = updated;
  }

  static Future<void> simpanBudget({
    required String kategori,
    required double batasNominal,
    double? terpakai,
    bool? sudahDigunakan,
  }) async {
    final userId = UserSession.currentUserId;
    final index = daftarBudget.indexWhere(
      (item) =>
          item.kategori.trim().toLowerCase() == kategori.trim().toLowerCase(),
    );
    final lama = index == -1 ? null : daftarBudget[index];
    final updated = BudgetModel(
      id: lama?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      kategori: kategori,
      batasNominal: batasNominal,
      terpakai: terpakai ?? lama?.terpakai ?? 0,
      sudahDigunakan: sudahDigunakan ?? lama?.sudahDigunakan ?? false,
    );

    await _databaseService.simpanBudget(updated.id, updated.toMap());
    if (UserSession.currentUser?.firebaseId != userId) return;
    if (index == -1) {
      daftarBudget.add(updated);
    } else {
      daftarBudget[index] = updated;
    }
  }

  static Future<void> hapusBudget(String id) async {
    final userId = UserSession.currentUserId;
    await _databaseService.hapusBudget(id);
    if (UserSession.currentUser?.firebaseId != userId) return;
    daftarBudget.removeWhere((item) => item.id == id);
  }

  static String ringkasanBudgetUntukAI() {
    if (daftarBudget.isEmpty) {
      return '- Belum ada target budget yang diatur bulan ini.';
    }

    final baris = daftarBudget
        .map((b) {
          final persen = (b.persentase * 100).toStringAsFixed(0);
          final status = b.isOverbudget
              ? 'OVERBUDGET'
              : b.persentase >= 1
              ? 'Batas tercapai'
              : 'Aman';
          final statusDigunakan = b.sudahDigunakan
              ? 'Sudah Digunakan'
              : 'Belum Digunakan';
          return '- ${b.kategori}: terpakai ${formatRupiah(b.nominalTerpakaiTampilan)} dari batas ${formatRupiah(b.batasNominal)} ($persen% - $status - $statusDigunakan)';
        })
        .join('\n');

    return baris;
  }
}
