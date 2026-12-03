import 'package:flutter/material.dart';

import '../widget/sidebar.dart';
import 'asisten_ai.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      drawer: const Sidebar(currentPage: 'Beranda'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Selamat Datang di DompetAI!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              // 2. Tombol untuk membuka halaman chat Asisten AI
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AsistenAiPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.smart_toy),
                label: const Text('Tanya Asisten DompetAI'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}