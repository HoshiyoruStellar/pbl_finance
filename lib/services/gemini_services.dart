import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/user.dart';
import 'database_services.dart';

class GeminiServices {
  static const String _apiKey = String.fromEnvironment('DompetAI_Key');
  static const String _model = 'gemini-3.5-flash-lite';

  static const String salamPembuka =
      'Halo! Ada yang mau kamu cek atau diskusikan soal keuanganmu hari ini?';

  static final List<Map<String, String>> riwayatChat = [
    {'pengirim': 'ai', 'teks': salamPembuka},
  ];

  static void clearRiwayatChat() {
    riwayatChat.clear();
  }

  static void resetRiwayatChat() {
    riwayatChat
      ..clear()
      ..add({'pengirim': 'ai', 'teks': salamPembuka});
  }

  static Future<void> muatRiwayatChat(String userId) async {
    riwayatChat.clear();
    final riwayat = await DatabaseService().getRiwayatChat(userId);
    if (UserSession.currentUser?.firebaseId != userId) return;

    if (riwayat.isEmpty) {
      riwayatChat.add({'pengirim': 'ai', 'teks': salamPembuka});
      return;
    }

    riwayatChat.addAll(
      riwayat.map(
        (pesan) => {
          'pengirim': pesan['pengirim'] ?? 'ai',
          'teks': pesan['teks'] ?? '',
        },
      ),
    );
  }

  // Membersihkan sisa simbol Markdown agar rapi di widget Text Flutter
  static String _bersihkanFormatTeks(String teks) {
    return teks
        .replaceAll('**', '')
        .replaceAll(RegExp(r'#{1,6}\s*'), '')
        .replaceAll(RegExp(r'^\s*\*\s+', multiLine: true), '- ')
        .replaceAll('*', '')
        .trim();
  }

  static Future<String> tanyaAsistenKeuangan({
    required String pesanPengguna,
    required String ringkasanKeuangan,
  }) async {
    if (_apiKey.isEmpty) {
      return 'API Key DompetAI belum dikonfigurasi. Jalankan aplikasi dengan parameter --dart-define=DompetAI_Key=API_KEY_ANDA.';
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    final instruksiSistem =
        '''
Kamu adalah DompetAI, teman diskusi keuangan pribadi di aplikasi DompetAI.

Gaya bicara & aturan wajib:
1. Gunakan bahasa Indonesia yang santai, natural, dan akrab (pakai "aku" dan "kamu"), seperti teman yang paham ngatur uang.
2. Langsung jawab inti pertanyaan. JANGAN memperkenalkan diri ulang ("Halo! Saya DompetAI...") dan JANGAN memuji berlebihan ("Wah, luar biasa!").
3. Jawaban singkat, padat, dan to the point: maksimal 3-4 kalimat atau maksimal 3 poin singkat. Jangan mengulang-ulang rincian saldo jika tidak ditanyakan.
4. DILARANG KERAS memakai simbol Markdown seperti **, *, ###, #, _, atau backtick. Gunakan teks biasa saja; jika membuat daftar, pakai tanda strip (-) atau angka (1.).
5. Gunakan data keuangan berikut sebagai acuan:
$ringkasanKeuangan
''';

    // Susun riwayat percakapan agar AI nyambung dengan chat sebelumnya
    final contents = [];
    final historiTerakhir = riwayatChat.length > 8
        ? riwayatChat.sublist(riwayatChat.length - 8)
        : riwayatChat;

    for (final item in historiTerakhir) {
      final pengirim = item['pengirim'] ?? '';
      final teks = item['teks'] ?? '';

      // Lewati salam pembuka awal atau pesan error agar urutan role tetap valid
      if (teks.isEmpty ||
          teks.startsWith('Halo! Ada yang mau kamu cek') ||
          teks.startsWith('API Key DompetAI belum dikonfigurasi') ||
          teks.startsWith('Gagal terhubung') ||
          teks.startsWith('Koneksi bermasalah')) {
        continue;
      }

      final role = pengirim == 'user' ? 'user' : 'model';

      // Pastikan percakapan selalu diawali 'user' dan bergantian role
      if (contents.isEmpty && role != 'user') continue;
      if (contents.isNotEmpty && contents.last['role'] == role) {
        contents.last['parts'][0]['text'] += '\n$teks';
      } else {
        contents.add({
          'role': role,
          'parts': [
            {'text': teks},
          ],
        });
      }
    }

    // Cadangan jika riwayat kosong
    if (contents.isEmpty) {
      contents.add({
        'role': 'user',
        'parts': [
          {'text': pesanPengguna},
        ],
      });
    }

    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'systemInstruction': {
            'parts': [
              {'text': instruksiSistem},
            ],
          },
          'contents': contents,
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 350},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'];

        if (candidates == null || candidates is! List || candidates.isEmpty) {
          return 'Maaf, aku belum bisa memproses pertanyaan itu. Coba ulangi ya.';
        }

        final teksBalasan =
            candidates[0]['content']?['parts']?[0]?['text']?.toString() ?? '';

        final hasilBersih = _bersihkanFormatTeks(teksBalasan);
        return hasilBersih.isEmpty ? 'Balasan AI kosong.' : hasilBersih;
      } else {
        String pesanError = 'Terjadi kesalahan pada server.';
        try {
          final errorData = jsonDecode(response.body);
          pesanError = errorData['error']?['message'] ?? pesanError;
        } catch (_) {}
        return 'Gagal terhubung ke Gemini API (${response.statusCode}): $pesanError';
      }
    } catch (e) {
      return 'Koneksi bermasalah. Pastikan internet aktif.\nDetail: $e';
    }
  }
}
