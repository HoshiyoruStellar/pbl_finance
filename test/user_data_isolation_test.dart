import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbl_finance/model/user.dart';
import 'package:pbl_finance/services/budget_services.dart';
import 'package:pbl_finance/services/database_services.dart';
import 'package:pbl_finance/services/gemini_services.dart';

void main() {
  setUp(() {
    UserSession.currentUser = null;
    BudgetServices.clearCache();
    GeminiServices.clearRiwayatChat();
  });

  tearDown(() {
    UserSession.currentUser = null;
    BudgetServices.clearCache();
    GeminiServices.clearRiwayatChat();
  });

  test('current user id is the Firebase user key', () {
    UserSession.currentUser = User(
      id: 42,
      firebaseId: 'firebase-user-key',
      nama: 'User',
      email: 'user@example.com',
      password: 'password',
    );

    expect(UserSession.currentUserId, 'firebase-user-key');
  });

  test('transaction reads and writes use the active user path', () async {
    final requests = <http.Request>[];
    await http.runWithClient(
      () async {
        UserSession.currentUser = _user('user-a');
        final database = DatabaseService();
        await database.getTransaksi();
        await database.tambahTransaksi({'id': 42});
        await database.updateTransaksi('transaction-1', {'id': 42});
        await database.hapusTransaksi('transaction-1');

        UserSession.currentUser = _user('user-b');
        await database.getTransaksi();
      },
      () => MockClient((request) async {
        requests.add(request);
        return http.Response('null', 200);
      }),
    );

    expect(
      requests[0].url.path,
      endsWith('/user_data/user-a/transactions.json'),
    );
    expect(
      requests[1].url.path,
      endsWith('/user_data/user-a/transactions.json'),
    );
    expect(
      requests[2].url.path,
      endsWith('/user_data/user-a/transactions/transaction-1.json'),
    );
    expect(
      requests[3].url.path,
      endsWith('/user_data/user-a/transactions/transaction-1.json'),
    );
    expect(
      requests[4].url.path,
      endsWith('/user_data/user-b/transactions.json'),
    );
    expect(jsonDecode(requests[1].body)['user_id'], 'user-a');
    expect(jsonDecode(requests[2].body)['user_id'], 'user-a');
  });

  test('budgets and chat history are reloaded separately per user', () async {
    final paths = <String>[];
    await http.runWithClient(
      () async {
        UserSession.currentUser = _user('user-a');
        await BudgetServices.muatDariDatabase();
        expect(BudgetServices.daftarBudget.single.kategori, 'Makanan');
        await BudgetServices.simpanBudget(
          kategori: 'Makanan',
          batasNominal: 600000,
          sudahDigunakan: true,
        );
        final budget = BudgetServices.daftarBudget.single;
        await BudgetServices.ubahStatusDigunakan(budget.id, false);
        await BudgetServices.hapusBudget(budget.id);
        await GeminiServices.muatRiwayatChat(UserSession.currentUserId);
        expect(GeminiServices.riwayatChat.last['teks'], 'Pesan privat user A');
        await DatabaseService().simpanPesanChat(
          UserSession.currentUserId,
          'user',
          'Pesan baru',
        );

        UserSession.currentUser = _user('user-b');
        BudgetServices.clearCache();
        GeminiServices.clearRiwayatChat();
        await BudgetServices.muatDariDatabase();
        await GeminiServices.muatRiwayatChat(UserSession.currentUserId);

        expect(BudgetServices.daftarBudget, isEmpty);
        expect(GeminiServices.riwayatChat, [
          {'pengirim': 'ai', 'teks': GeminiServices.salamPembuka},
        ]);
      },
      () => MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path.endsWith('/user-a/budgets.json')) {
          return http.Response(
            jsonEncode({
              'budget-1': {
                'kategori': 'Makanan',
                'batas_nominal': 500000,
                'terpakai': 0,
                'sudah_digunakan': false,
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/riwayat_chat/user-a.json')) {
          return http.Response(
            jsonEncode({
              'chat-1': {
                'pengirim': 'user',
                'teks': 'Pesan privat user A',
                'created_at': '2026-12-09T10:00:00.000',
              },
            }),
            200,
          );
        }
        return http.Response('null', 200);
      }),
    );

    expect(paths, contains('/user_data/user-a/budgets.json'));
    expect(paths, contains('/user_data/user-b/budgets.json'));
    expect(paths, contains('/user_data/user-a/budgets/budget-1.json'));
    expect(paths, contains('/riwayat_chat/user-a.json'));
    expect(paths, contains('/riwayat_chat/user-b.json'));
    expect(
      paths.any((path) => path.startsWith('/riwayat_chat/user-a/')),
      isTrue,
    );
  });
}

User _user(String id) {
  return User(
    firebaseId: id,
    nama: id,
    email: '$id@example.com',
    password: 'password',
  );
}
