class User {
  const User({
    this.id = 0,
    this.firebaseId,
    required this.nama,
    required this.email,
    required this.password,
    this.noHp = '',
    this.pekerjaan = '',
  });

  final int id;
  final String? firebaseId;
  final String nama;
  final String email;
  final String password;
  final String noHp;
  final String pekerjaan;

  factory User.fromJson(String firebaseId, Map<String, dynamic> json) {
    return User(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      firebaseId: firebaseId,
      nama: json['nama']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      noHp: json['no_hp']?.toString() ?? '',
      pekerjaan: json['pekerjaan']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'email': email,
      'password': password,
      'no_hp': noHp,
      'pekerjaan': pekerjaan,
    };
  }
}

class UserSession {
  static User? currentUser;

  static String get currentUserId {
    final id = currentUser?.firebaseId;
    if (id == null || id.isEmpty) {
      throw StateError('Tidak ada user yang sedang login');
    }
    return id;
  }

  static String get userId => currentUserId;
}
