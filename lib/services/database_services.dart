import 'dart:convert';
import 'package:http/http.dart' as http;

import '../model/user.dart';

typedef JsonMap = Map<String, dynamic>;
typedef ChatMap = Map<String, String>;

class DatabaseService {
  static const String baseUrl =
      'https://dompetai-633ab-default-rtdb.asia-southeast1.firebasedatabase.app';

  static const String transaksiUrl = '$baseUrl/transaksi.json';
  static const String usersUrl = '$baseUrl/users.json';

  // ==================== TRANSAKSI ====================

  Future<List<JsonMap>> getTransaksi() async {
    final response = await http.get(Uri.parse(transaksiUrl));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded == null) return [];

      final JsonMap dataMap = JsonMap.from(decoded);
      final List<JsonMap> listTransaksi = [];

      dataMap.forEach((id, value) {
        listTransaksi.add({
          ...JsonMap.from(value),
          'firebaseId': id,
        });
      });

      return listTransaksi;
    }
    throw Exception('Gagal memuat data transaksi');
  }

  Future<void> tambahTransaksi(JsonMap data) async {
    final response = await http.post(
      Uri.parse(transaksiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menyimpan transaksi');
    }
  }

  Future<void> updateTransaksi(String id, JsonMap data) async {
    final urlUpdate = '$baseUrl/transaksi/$id.json';
    final response = await http.patch(
      Uri.parse(urlUpdate),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal memperbarui transaksi');
    }
  }

  Future<void> hapusTransaksi(String id) async {
    final urlHapus = '$baseUrl/transaksi/$id.json';
    final response = await http.delete(Uri.parse(urlHapus));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus transaksi');
    }
  }

  // ==================== USER & PROFIL ====================

  Future<User?> loginUser(String email, String password) async {
    final response = await http.get(Uri.parse(usersUrl));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded == null) return null;

      final JsonMap dataMap = JsonMap.from(decoded);
      for (final entry in dataMap.entries) {
        final userMap = JsonMap.from(entry.value);
        final dbEmail = (userMap['email']?.toString() ?? '').toLowerCase();
        final dbPassword = userMap['password']?.toString() ?? '';

        if (dbEmail == email.trim().toLowerCase() && dbPassword == password) {
          final user = User.fromJson(entry.key, userMap);
          UserSession.currentUser = user;
          return user;
        }
      }
      return null;
    }
    throw Exception('Gagal terhubung ke server autentikasi');
  }

  Future<User> registerUser(User userBaru) async {
    final cekResponse = await http.get(Uri.parse(usersUrl));
    if (cekResponse.statusCode == 200) {
      final decoded = jsonDecode(cekResponse.body);
      if (decoded != null) {
        final JsonMap dataMap = JsonMap.from(decoded);
        final sudahAda = dataMap.values.any((val) {
          final map = JsonMap.from(val);
          return (map['email']?.toString() ?? '').toLowerCase() ==
              userBaru.email.trim().toLowerCase();
        });
        if (sudahAda) {
          throw Exception('Email sudah terdaftar, silakan langsung masuk.');
        }
      }
    }

    final response = await http.post(
      Uri.parse(usersUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(userBaru.toJson()),
    );

    if (response.statusCode == 200) {
      final resBody = JsonMap.from(jsonDecode(response.body));
      final generatedId = resBody['name']?.toString();
      final userTersimpan = User(
        id: userBaru.id,
        firebaseId: generatedId,
        nama: userBaru.nama,
        email: userBaru.email,
        password: userBaru.password,
        noHp: userBaru.noHp,
        pekerjaan: userBaru.pekerjaan,
      );
      UserSession.currentUser = userTersimpan;
      return userTersimpan;
    }
    throw Exception('Gagal mendaftarkan akun');
  }

  Future<void> updateProfilUser(User user) async {
    if (user.firebaseId == null) {
      throw Exception('ID pengguna tidak ditemukan');
    }

    final urlUser = '$baseUrl/users/${user.firebaseId}.json';
    final response = await http.patch(
      Uri.parse(urlUser),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(user.toJson()),
    );

    if (response.statusCode == 200) {
      UserSession.currentUser = user;
      return;
    }
    throw Exception('Gagal memperbarui profil pengguna');
  }

  // ==================== RIWAYAT CHAT AI ====================

  Future<List<ChatMap>> getRiwayatChat(String userId) async {
    final urlChat = '$baseUrl/riwayat_chat/$userId.json';
    final response = await http.get(Uri.parse(urlChat));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded == null) return [];

      final JsonMap dataMap = JsonMap.from(decoded);
      final sortedKeys = dataMap.keys.toList()..sort();
      final List<ChatMap> hasil = [];

      for (final key in sortedKeys) {
        final item = JsonMap.from(dataMap[key]);
        hasil.add({
          'pengirim': item['pengirim']?.toString() ?? 'ai',
          'teks': item['teks']?.toString() ?? '',
        });
      }
      return hasil;
    }
    throw Exception('Gagal memuat riwayat chat');
  }

  Future<void> simpanPesanChat(
    String userId,
    String pengirim,
    String teks,
  ) async {
    final urlChat = '$baseUrl/riwayat_chat/$userId.json';
    final response = await http.post(
      Uri.parse(urlChat),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'pengirim': pengirim,
        'teks': teks,
        'waktu': DateTime.now().toIso8601String(),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menyimpan pesan chat');
    }
  }

  Future<void> hapusSemuaChat(String userId) async {
    final urlChat = '$baseUrl/riwayat_chat/$userId.json';
    final response = await http.delete(Uri.parse(urlChat));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus riwayat chat');
    }
  }
}