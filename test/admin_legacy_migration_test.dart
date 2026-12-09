import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbl_finance/model/user.dart';
import 'package:pbl_finance/services/database_services.dart';

void main() {
  test('admin login claims only ownerless legacy transaction, budget and chat records', () async {
    final requests = <http.Request>[];
    late final User? user;

    await http.runWithClient(
      () async {
        user = await DatabaseService().loginUser('admin@example.com', 'secret');
      },
      () => MockClient((request) async {
        requests.add(request);
        switch (request.method) {
          case 'GET':
            switch (request.url.path) {
              case '/users.json':
                return http.Response(
                  jsonEncode({
                    'admin-firebase-key': {
                      'id': 42,
                      'username': 'admin',
                      'email': 'admin@example.com',
                      'password': 'secret',
                    },
                  }),
                  200,
                );
              case '/transaksi.json':
                return http.Response(
                  jsonEncode({
                    'legacy-tx': {'nominal': 12000},
                    'other-tx': {'nominal': 5000, 'user_id': 'other-user'},
                  }),
                  200,
                );
              case '/budgets.json':
                return http.Response(
                  jsonEncode({
                    'legacy-budget': {'kategori': 'Makanan'},
                    'other-budget': {
                      'kategori': 'Transportasi',
                      'user_id': 'other-user',
                    },
                  }),
                  200,
                );
              case '/chat_history.json':
                return http.Response(
                  jsonEncode({
                    'legacy-chat': {'pengirim': 'user', 'teks': 'Riwayat lama'},
                    'other-chat': {
                      'pengirim': 'user',
                      'teks': 'Privat',
                      'user_id': 'other-user',
                    },
                  }),
                  200,
                );
              default:
                return http.Response('null', 200);
            }
          case 'PUT':
            return http.Response('{}', 200);
          case 'DELETE':
            return http.Response('null', 200);
          default:
            return http.Response('null', 200);
        }
      }),
    );

    expect(user?.firebaseId, 'admin-firebase-key');
    final writes = requests.where((request) => request.method == 'PUT');
    expect(
      writes.map((request) => request.url.path),
      containsAll([
        '/user_data/admin-firebase-key/transactions/legacy-tx.json',
        '/user_data/admin-firebase-key/budgets/legacy-budget.json',
        '/riwayat_chat/admin-firebase-key/legacy-chat.json',
      ]),
    );
    for (final request in writes) {
      expect(jsonDecode(request.body)['user_id'], 'admin-firebase-key');
    }

    final deletedPaths = requests
        .where((request) => request.method == 'DELETE')
        .map((request) => request.url.path)
        .toList();
    expect(deletedPaths, contains('/transaksi/legacy-tx.json'));
    expect(deletedPaths, contains('/budgets/legacy-budget.json'));
    expect(deletedPaths, contains('/chat_history/legacy-chat.json'));
    expect(deletedPaths, isNot(contains('/transaksi/other-tx.json')));
    expect(deletedPaths, isNot(contains('/budgets/other-budget.json')));
    expect(deletedPaths, isNot(contains('/chat_history/other-chat.json')));
  });

  test('non-admin login does not access global legacy records', () async {
    final requests = <http.Request>[];
    await http.runWithClient(
      () async {
        await DatabaseService().loginUser('user@example.com', 'secret');
      },
      () => MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'user-firebase-key': {
              'id': 43,
              'username': 'user',
              'email': 'user@example.com',
              'password': 'secret',
            },
          }),
          200,
        );
      }),
    );

    expect(requests, hasLength(1));
    expect(requests.single.url.path, '/users.json');
  });
}
