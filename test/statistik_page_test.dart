import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbl_finance/model/user.dart';
import 'package:pbl_finance/ui/statistik_page.dart';

void main() {
  tearDown(() {
    UserSession.currentUser = null;
  });

  testWidgets(
    'statistics filter updates totals and charts for the active user',
    (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day).toIso8601String();
      final previousMonth = DateTime(now.year, now.month, 0).toIso8601String();
      final userId = 'stats-user';
      UserSession.currentUser = _user(userId);
      final requestedPaths = <String>[];

      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: StatistikPage()));
          await tester.pumpAndSettle();

          expect(find.text('Total Pemasukan'), findsOneWidget);
          expect(find.text('Rp 100.000'), findsWidgets);
          expect(find.text('Rp 20.000'), findsWidgets);
          expect(find.text('Rp 50.000'), findsWidgets);
          expect(find.text('Budget'), findsNWidgets(2));
          expect(find.text('50.0%'), findsOneWidget);
          expect(find.byType(PieChart), findsOneWidget);
          await tester.drag(find.byType(ListView), const Offset(0, -650));
          await tester.pumpAndSettle();
          expect(find.text('Realisasi Anggaran'), findsOneWidget);
          expect(find.textContaining('250.000'), findsOneWidget);
          expect(find.byType(BarChart), findsOneWidget);

          await tester.drag(find.byType(ListView), const Offset(0, 900));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Semua Waktu'));
          await tester.tap(find.text('Semua Waktu'));
          await tester.pumpAndSettle();

          expect(find.text('Rp 90.000'), findsWidgets);
          expect(find.text('Transport'), findsOneWidget);

          await tester.drag(find.byType(ListView), const Offset(0, 900));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Minggu Ini'));
          await tester.tap(find.text('Minggu Ini'));
          await tester.pumpAndSettle();
          expect(find.text('Rp 50.000'), findsWidgets);
          expect(find.text('Rp 20.000'), findsWidgets);
          expect(find.text('Transport'), findsNothing);
        },
        () => MockClient((request) async {
          requestedPaths.add(request.url.path);
          if (request.url.path.endsWith('/budgets.json')) {
            return http.Response(
              jsonEncode({
                'food-budget': {
                  'kategori': 'Makanan',
                  'batas_nominal': 20000,
                  'terpakai': 0,
                  'sudah_digunakan': true,
                },
                'shopping-budget': {
                  'kategori': 'Belanja',
                  'batas_nominal': 30000,
                  'terpakai': 0,
                  'sudah_digunakan': true,
                },
                'unused-budget': {
                  'kategori': 'Tagihan',
                  'batas_nominal': 200000,
                  'terpakai': 0,
                  'sudah_digunakan': false,
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'income': {
                'id': 1,
                'judul_transaksi': 'Gaji',
                'nominal': 100000,
                'tipe_transaksi': 'Pemasukan',
                'nama_kategori': 'Gaji',
                'tanggal': today,
              },
              'food': {
                'id': 2,
                'judul_transaksi': 'Makan',
                'nominal': 20000,
                'tipe_transaksi': 'Pengeluaran',
                'nama_kategori': 'Makanan',
                'tanggal': today,
              },
              'transport': {
                'id': 3,
                'judul_transaksi': 'Transport',
                'nominal': 40000,
                'tipe_transaksi': 'Pengeluaran',
                'nama_kategori': 'Transport',
                'tanggal': previousMonth,
              },
            }),
            200,
          );
        }),
      );

      expect(requestedPaths, contains('/user_data/$userId/transactions.json'));
      expect(requestedPaths, contains('/user_data/$userId/budgets.json'));
    },
  );

  testWidgets('empty period shows an empty state without rendering charts', (
    tester,
  ) async {
    UserSession.currentUser = _user('empty-stats-user');

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: StatistikPage()));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada transaksi pada periode ini'), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);
      expect(find.textContaining('NaN'), findsNothing);
      expect(find.textContaining('Infinity'), findsNothing);
    }, () => MockClient((_) async => http.Response('null', 200)));
  });
}

User _user(String firebaseId) {
  return User(
    firebaseId: firebaseId,
    nama: firebaseId,
    email: '$firebaseId@example.com',
    password: 'password',
  );
}
