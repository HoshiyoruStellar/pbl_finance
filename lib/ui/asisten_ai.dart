import 'package:flutter/material.dart';
import 'package:pbl_finance/services/gemini_services.dart';

class AsistenAiPage extends StatefulWidget {
  const AsistenAiPage({super.key});

  @override
  State<AsistenAiPage> createState() => _AsistenAiPageState();
}

class _AsistenAiPageState extends State<AsistenAiPage> {
  final TextEditingController _pesanController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final _daftarChat = GeminiServices.riwayatChat;

  bool _sedangMemuat = false;

  String _ambilRingkasanKeuangan() {
    return '''
- Total Pemasukan Bulan Ini: Rp3.500.000
- Total Pengeluaran Bulan Ini: Rp2.150.000
- Sisa Saldo: Rp1.350.000
- Rincian Kategori: Makanan & Minuman (Rp1.100.000), Transportasi (Rp450.000), Tagihan & Internet (Rp350.000), Hiburan (Rp250.000)
''';
  }

  Future<void> _kirimPesan([String? teksCepat]) async {
    final teks = (teksCepat ?? _pesanController.text).trim();
    if (teks.isEmpty || _sedangMemuat) return;

    setState(() {
      _daftarChat.add({'pengirim': 'user', 'teks': teks});
      _sedangMemuat = true;
      if (teksCepat == null) _pesanController.clear();
    });
    _scrollKeBawah();

    final balasanAi = await GeminiServices.tanyaAsistenKeuangan(
      pesanPengguna: teks,
      ringkasanKeuangan: _ambilRingkasanKeuangan(),
    );

    if (!mounted) return;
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
      ),
      body: Column(
        children: [
          // Daftar pesan chat
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _daftarChat.length,
              itemBuilder: (context, index) {
                final item = _daftarChat[index];
                final isUser = item['pengirim'] == 'user';

                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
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
                      color: isUser
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      item['teks'] ?? '',
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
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
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('DompetAI sedang menganalisis...'),
                ],
              ),
            ),

          // Tombol pertanyaan cepat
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

          // Kolom ketik pesan
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesanController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _kirimPesan(),
                      decoration: InputDecoration(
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
        ],
      ),
    );
  }
}