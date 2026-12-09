import 'package:flutter/material.dart';

import '../model/user.dart';
import '../services/budget_services.dart';
import '../services/database_services.dart';
import '../services/gemini_services.dart';
import '../utils/app_colors.dart';
import '../utils/format_rupiah.dart';

class AsistenAiPage extends StatefulWidget {
  const AsistenAiPage({super.key});

  @override
  State<AsistenAiPage> createState() => _AsistenAiPageState();
}

class _AsistenAiPageState extends State<AsistenAiPage> {
  final TextEditingController _pesanController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final DatabaseService _dbService = DatabaseService();

  final _daftarChat = GeminiServices.riwayatChat;

  bool _sedangMemuat = false;
  bool _sedangMemuatRiwayat = true;

  @override
  void initState() {
    super.initState();
    _muatRiwayatChat();
  }

  Future<void> _muatRiwayatChat() async {
    final userId = UserSession.currentUserId;
    setState(() => _sedangMemuatRiwayat = true);
    try {
      await GeminiServices.muatRiwayatChat(userId);
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      setState(() {});
      _scrollKeBawah();
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat riwayat chat: $e')));
    } finally {
      if (mounted) {
        setState(() => _sedangMemuatRiwayat = false);
      }
    }
  }

  Future<void> _konfirmasiHapusRiwayat() async {
    final userId = UserSession.currentUserId;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus riwayat chat?'),
        content: const Text(
          'Seluruh percakapan dengan Asisten DompetAI akan dihapus dari database.',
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

    if (konfirmasi != true ||
        !mounted ||
        UserSession.currentUser?.firebaseId != userId) {
      return;
    }

    try {
      await _dbService.hapusSemuaChat(userId);
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      GeminiServices.resetRiwayatChat();
      setState(() {});
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus riwayat chat: $e')),
      );
    }
  }

  Future<String> _ambilRingkasanKeuangan(String userId) async {
    try {
      final data = await _dbService.getTransaksi();
      if (UserSession.currentUser?.firebaseId != userId) {
        return 'Data akun berubah saat ringkasan sedang dimuat.';
      }
      if (data.isEmpty) {
        final sisaSaldo = -BudgetServices.totalBudgetSudahDigunakan;
        return '''
- Total Pemasukan: Rp0
- Total Pengeluaran: Rp0
- Sisa Saldo: ${formatRupiah(sisaSaldo)}
- Status: Belum ada transaksi yang tercatat di database.
''';
      }

      double totalPemasukan = 0;
      double totalPengeluaran = 0;
      final Map<String, double> pengeluaranPerKategori = {};
      final List<String> daftarTransaksiTeks = [];

      for (final item in data) {
        final judul = item['judul_transaksi']?.toString() ?? '-';
        final nominal = (item['nominal'] as num?)?.toDouble() ?? 0;
        final tipe = item['tipe_transaksi']?.toString() ?? 'Pengeluaran';
        final kategori = item['nama_kategori']?.toString() ?? 'Umum';
        final tanggalRaw = item['tanggal']?.toString() ?? '';
        final tanggal = DateTime.tryParse(tanggalRaw);
        final tanggalStr = tanggal != null
            ? '${tanggal.day.toString().padLeft(2, '0')}/${tanggal.month.toString().padLeft(2, '0')}/${tanggal.year}'
            : tanggalRaw;

        if (tipe.toLowerCase() == 'pemasukan') {
          totalPemasukan += nominal;
        } else {
          totalPengeluaran += nominal;
          pengeluaranPerKategori[kategori] =
              (pengeluaranPerKategori[kategori] ?? 0) + nominal;
        }

        daftarTransaksiTeks.add(
          '  * [$tipe] $judul ($kategori): ${formatRupiah(nominal)} pada $tanggalStr',
        );
      }

      final sisaSaldo =
          totalPemasukan -
          totalPengeluaran -
          BudgetServices.totalBudgetSudahDigunakan;
      final rincianKategori = pengeluaranPerKategori.isEmpty
          ? 'Belum ada pengeluaran'
          : pengeluaranPerKategori.entries
                .map((e) => '${e.key} (${formatRupiah(e.value)})')
                .join(', ');

      return '''
- Total Pemasukan: ${formatRupiah(totalPemasukan)}
- Total Pengeluaran: ${formatRupiah(totalPengeluaran)}
- Sisa Saldo: ${formatRupiah(sisaSaldo)}
- Rincian Pengeluaran per Kategori: $rincianKategori
- Daftar Transaksi Tercatat:
${daftarTransaksiTeks.join('\n')}
''';
    } catch (e) {
      return 'Gagal memuat data transaksi terbaru dari database ($e).';
    }
  }

  Future<void> _kirimPesan([String? teksCepat]) async {
    final teks = (teksCepat ?? _pesanController.text).trim();
    if (teks.isEmpty || _sedangMemuat) return;

    final userId = UserSession.currentUserId;

    setState(() {
      _daftarChat.add({'pengirim': 'user', 'teks': teks});
      _sedangMemuat = true;
      if (teksCepat == null) _pesanController.clear();
    });
    _scrollKeBawah();

    try {
      await _dbService.simpanPesanChat(userId, 'user', teks);
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal simpan chat ke database: $e')),
      );
    }

    if (!mounted || UserSession.currentUser?.firebaseId != userId) return;

    final ringkasan = await _ambilRingkasanKeuangan(userId);
    if (!mounted || UserSession.currentUser?.firebaseId != userId) return;

    final balasanAi = await GeminiServices.tanyaAsistenKeuangan(
      pesanPengguna: teks,
      ringkasanKeuangan: ringkasan,
    );
    if (!mounted || UserSession.currentUser?.firebaseId != userId) return;

    try {
      await _dbService.simpanPesanChat(userId, 'ai', balasanAi);
    } catch (e) {
      if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal simpan balasan AI ke database: $e')),
      );
    }

    if (!mounted || UserSession.currentUser?.firebaseId != userId) return;
    setState(() {
      _daftarChat.add({'pengirim': 'ai', 'teks': balasanAi});
      _sedangMemuat = false;
    });
    _scrollKeBawah();
  }

  void _scrollKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _pesanController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final saranPertanyaan = [
      'Analisis pengeluaran saya bulan ini',
      'Kategori mana yang paling boros?',
      'Beri saran hemat harian',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten DompetAI'),
        centerTitle: true,
        actions: [
          if (_daftarChat.length > 1)
            IconButton(
              tooltip: 'Hapus riwayat chat',
              onPressed: _sedangMemuat ? null : _konfirmasiHapusRiwayat,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _sedangMemuatRiwayat
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _daftarChat.length,
                    itemBuilder: (context, index) {
                      final item = _daftarChat[index];
                      final isUser = item['pengirim'] == 'user';

                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          decoration: BoxDecoration(
                            color: isUser ? AppColors.cyan : Colors.white,
                            border: isUser
                                ? null
                                : Border.all(color: const Color(0xFFE5E7EB)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            item['teks'] ?? '',
                            style: TextStyle(
                              color: isUser ? AppColors.onCyan : Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_sedangMemuat)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      color: AppColors.cyanBright,
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text('DompetAI sedang menganalisis...'),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: saranPertanyaan.map((saran) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(saran),
                    onPressed: _sedangMemuat ? null : () => _kirimPesan(saran),
                  ),
                );
              }).toList(),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pesanController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _kirimPesan(),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: 'Tanya sesuatu tentang keuanganmu...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sedangMemuat ? null : () => _kirimPesan(),
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
