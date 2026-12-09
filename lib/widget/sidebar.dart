import 'package:flutter/material.dart';

import '../model/user.dart';
import '../services/budget_services.dart';
import '../services/gemini_services.dart';
import '../ui/beranda.dart';
import '../ui/budget_page.dart';
import '../ui/login.dart';
import '../ui/profil_page.dart';
import '../ui/statistik_page.dart';
import '../ui/transaksi_page.dart';
import '../utils/app_colors.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key, this.currentPage = ''});

  final String currentPage;

  void _navigate(BuildContext context, String page) {
    Navigator.pop(context);
    if (page == currentPage) return;

    final destination = switch (page) {
      'Beranda' => const BerandaPage(),
      'Transaksi' => const TransaksiPage(),
      'Budget' => const BudgetPage(),
      'Statistik' => const StatistikPage(),
      'Profil' => const ProfilPage(),
      _ => null,
    };
    if (destination == null) return;

    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
  }

  void _logout(BuildContext context) {
    UserSession.currentUser = null;
    BudgetServices.clearCache();
    GeminiServices.clearRiwayatChat();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = UserSession.currentUser;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF00BCD4)),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      size: 36,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      user?.nama ?? 'DompetAI',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (user != null)
                      Text(
                        user.email,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: const Color(0xFFE0F7FA)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ),
            _menuItem(context, 'Beranda', Icons.home_outlined),
            _menuItem(context, 'Transaksi', Icons.receipt_long_outlined),
            _menuItem(context, 'Budget', Icons.account_balance_wallet_outlined),
            _menuItem(context, 'Statistik', Icons.bar_chart_rounded),
            _menuItem(context, 'Profil', Icons.person_outline),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(BuildContext context, String page, IconData icon) {
    return ListTile(
      leading: Icon(icon),
      title: Text(page),
      selected: currentPage == page,
      selectedTileColor: AppColors.cyanLight,
      selectedColor: const Color(0xFF00838F),
      onTap: () => _navigate(context, page),
    );
  }
}
