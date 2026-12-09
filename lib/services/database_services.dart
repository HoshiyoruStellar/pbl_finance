import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/user.dart';

typedef JsonMap = Map<String, dynamic>;
typedef ChatMap = Map<String, String>;

class DatabaseService {
  static const String baseUrl =
      'https://dompetai-633ab-default-rtdb.asia-southeast1.firebasedatabase.app';

  static const String usersUrl = '$baseUrl/users.json';

  // ==================== TRANSAKSI ====================

  Future<List<JsonMap>> getTransaksi() async {
    final userId = UserSession.currentUserId;
    final transaksiUrl = '$baseUrl/user_data/$userId/transactions.json';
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
          'user_id': userId,
        });
      });

      return listTransaksi;
    }
    throw Exception('Gagal memuat data transaksi');
  }

  Future<void> tambahTransaksi(JsonMap data) async {
    final userId = UserSession.currentUserId;
    final transaksiUrl = '$baseUrl/user_data/$userId/transactions.json';
    final response = await http.post(
      Uri.parse(transaksiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({...data, 'user_id': userId}),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menyimpan transaksi');
    }
  }

  Future<void> updateTransaksi(String id, JsonMap data) async {
    final userId = UserSession.currentUserId;
    final urlUpdate = '$baseUrl/user_data/$userId/transactions/$id.json';
    final response = await http.patch(
      Uri.parse(urlUpdate),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({...data, 'user_id': userId}),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal memperbarui transaksi');
    }
  }

  Future<void> hapusTransaksi(String id) async {
    final userId = UserSession.currentUserId;
    final urlHapus = '$baseUrl/user_data/$userId/transactions/$id.json';
    final response = await http.delete(Uri.parse(urlHapus));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus transaksi');
    }
  }

  // ==================== BUDGET ====================

  Future<List<JsonMap>> getBudgets() async {
    final userId = UserSession.currentUserId;
    final budgetsUrl = '$baseUrl/user_data/$userId/budgets.json';
    final response = await http.get(Uri.parse(budgetsUrl));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded == null) return [];

      final JsonMap dataMap = JsonMap.from(decoded);
      return dataMap.entries.map((entry) {
        return {
          ...JsonMap.from(entry.value),
          'id': entry.key,
          'user_id': userId,
        };
      }).toList();
    }
    throw Exception('Gagal memuat data budget');
  }

  Future<void> simpanBudget(String id, JsonMap data) async {
    final userId = UserSession.currentUserId;
    final urlBudget = '$baseUrl/user_data/$userId/budgets/$id.json';
    final response = await http.put(
      Uri.parse(urlBudget),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({...data, 'user_id': userId}),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menyimpan budget');
    }
  }

  Future<void> hapusBudget(String id) async {
    final userId = UserSession.currentUserId;
    final urlBudget = '$baseUrl/user_data/$userId/budgets/$id.json';
    final response = await http.delete(Uri.parse(urlBudget));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus budget');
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
          if (_isAdminAccount(entry.key, userMap)) {
            await _klaimDataLamaAdmin(entry.key);
          }
          return user;
        }
      }
      return null;
    }
    throw Exception('Gagal terhubung ke server autentikasi');
  }

  bool _isAdminAccount(String firebaseId, JsonMap user) {
    final identities = [
      firebaseId,
      user['id'],
      user['username'],
      user['user_name'],
      user['nama'],
      user['role'],
      user['user_type'],
    ].map((value) => value?.toString().trim().toLowerCase() ?? '');

    if (identities.contains('admin')) return true;
    final email = user['email']?.toString().trim().toLowerCase() ?? '';
    return email.split('@').first == 'admin';
  }

  Future<void> _klaimDataLamaAdmin(String userId) async {
    await _pindahkanDataLama(
      '/transaksi',
      '/user_data/$userId/transactions',
      userId,
    );
    await _pindahkanDataLama('/budgets', '/user_data/$userId/budgets', userId);
    await _pindahkanDataLama('/chat_history', '/riwayat_chat/$userId', userId);
  }

  Future<void> _pindahkanDataLama(
    String legacyPath,
    String destinationPath,
    String userId,
  ) async {
    final legacyData = await _getJsonObject(legacyPath);
    if (legacyData == null) return;

    final legacyEntries = <MapEntry<String, JsonMap>>[];
    for (final entry in legacyData.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final record = JsonMap.from(value);
      final owner = record['user_id']?.toString().trim() ?? '';
      if (owner.isEmpty) legacyEntries.add(MapEntry(entry.key, record));
    }
    if (legacyEntries.isEmpty) return;

    final destinationData = await _getJsonObject(destinationPath) ?? {};
    for (final entry in legacyEntries) {
      final existingValue = destinationData[entry.key];
      if (existingValue is Map) {
        final existing = JsonMap.from(existingValue);
        final existingOwner = existing['user_id']?.toString().trim() ?? '';
        if (existingOwner.isNotEmpty && existingOwner != userId) {
          continue;
        }
        await _putJsonObject('$destinationPath/${entry.key}', {
          ...entry.value,
          ...existing,
          'user_id': userId,
        });
      } else {
        await _putJsonObject('$destinationPath/${entry.key}', {
          ...entry.value,
          'user_id': userId,
        });
      }

      await _deleteJsonNode('$legacyPath/${entry.key}');
    }
  }

  Future<JsonMap?> _getJsonObject(String path) async {
    final response = await http.get(Uri.parse('$baseUrl$path.json'));
    if (response.statusCode != 200) {
      throw Exception('Gagal membaca data lama dari $path');
    }

    final decoded = jsonDecode(response.body);
    if (decoded == null) return null;
    if (decoded is! Map) {
      throw FormatException('Format data pada $path tidak valid');
    }
    return JsonMap.from(decoded);
  }

  Future<void> _putJsonObject(String path, JsonMap data) async {
    final response = await http.put(
      Uri.parse('$baseUrl$path.json'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Gagal memindahkan data lama ke $path');
    }
  }

  Future<void> _deleteJsonNode(String path) async {
    final response = await http.delete(Uri.parse('$baseUrl$path.json'));
    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus salinan data lama dari $path');
    }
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
    _validasiUserAktif(userId);
    final urlChat = '$baseUrl/riwayat_chat/$userId.json';
    final response = await http.get(Uri.parse(urlChat));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded == null) return [];

      final JsonMap dataMap = JsonMap.from(decoded);
      final entries = dataMap.entries.toList()
        ..sort((a, b) {
          final waktuA =
              JsonMap.from(a.value)['created_at']?.toString() ??
              JsonMap.from(a.value)['waktu']?.toString() ??
              '';
          final waktuB =
              JsonMap.from(b.value)['created_at']?.toString() ??
              JsonMap.from(b.value)['waktu']?.toString() ??
              '';
          return waktuA.compareTo(waktuB);
        });
      final List<ChatMap> hasil = [];

      for (final entry in entries) {
        final item = JsonMap.from(entry.value);
        hasil.add({
          'id': entry.key,
          'user_id': userId,
          'pengirim': item['pengirim']?.toString() ?? 'ai',
          'teks': item['teks']?.toString() ?? '',
          'created_at':
              item['created_at']?.toString() ?? item['waktu']?.toString() ?? '',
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
    _validasiUserAktif(userId);
    final chatId = DateTime.now().microsecondsSinceEpoch.toString();
    final urlChat = '$baseUrl/riwayat_chat/$userId/$chatId.json';
    final response = await http.put(
      Uri.parse(urlChat),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': chatId,
        'user_id': userId,
        'pengirim': pengirim,
        'teks': teks,
        'created_at': DateTime.now().toIso8601String(),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menyimpan pesan chat');
    }
  }

  Future<void> hapusSemuaChat(String userId) async {
    _validasiUserAktif(userId);
    final urlChat = '$baseUrl/riwayat_chat/$userId.json';
    final response = await http.delete(Uri.parse(urlChat));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus riwayat chat');
    }
  }

  void _validasiUserAktif(String userId) {
    if (userId != UserSession.currentUserId) {
      throw StateError('Tidak dapat mengakses data user lain');
    }
  }
}
