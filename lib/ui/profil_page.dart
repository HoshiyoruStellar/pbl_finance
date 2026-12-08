import 'package:flutter/material.dart';

import '../model/user.dart';
import '../services/database_services.dart';
import '../widget/sidebar.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _dbService = DatabaseService();

  late final TextEditingController _namaController;
  late final TextEditingController _emailController;
  late final TextEditingController _noHpController;
  late final TextEditingController _pekerjaanController;
  late final TextEditingController _passwordController;

  bool _isEditing = false;
  bool _isSaving = false;
  bool _sembunyikanPassword = true;

  @override
  void initState() {
    super.initState();
    final user = UserSession.currentUser;
    _namaController = TextEditingController(text: user?.nama ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _noHpController = TextEditingController(text: user?.noHp ?? '');
    _pekerjaanController = TextEditingController(text: user?.pekerjaan ?? '');
    _passwordController = TextEditingController(text: user?.password ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _pekerjaanController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _mulaiEdit() {
    final user = UserSession.currentUser;
    _namaController.text = user?.nama ?? '';
    _emailController.text = user?.email ?? '';
    _noHpController.text = user?.noHp ?? '';
    _pekerjaanController.text = user?.pekerjaan ?? '';
    _passwordController.text = user?.password ?? '';
    setState(() {
      _isEditing = true;
      _sembunyikanPassword = true;
    });
  }

  void _batalEdit() {
    final user = UserSession.currentUser;
    _namaController.text = user?.nama ?? '';
    _emailController.text = user?.email ?? '';
    _noHpController.text = user?.noHp ?? '';
    _pekerjaanController.text = user?.pekerjaan ?? '';
    _passwordController.text = user?.password ?? '';
    setState(() {
      _isEditing = false;
      _sembunyikanPassword = true;
    });
  }

  Future<void> _simpanProfil() async {
    if (!_formKey.currentState!.validate()) return;
    final userSaatIni = UserSession.currentUser;
    if (userSaatIni == null) return;

    setState(() => _isSaving = true);
    try {
      final userUpdate = User(
        id: userSaatIni.id,
        firebaseId: userSaatIni.firebaseId,
        nama: _namaController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        noHp: _noHpController.text.trim(),
        pekerjaan: _pekerjaanController.text.trim(),
      );

      await _dbService.updateProfilUser(userUpdate);

      if (!mounted) return;
      setState(() {
        _isEditing = false;
        _sembunyikanPassword = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui di database.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui profil: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildItemTampil({
    required IconData icon,
    required String label,
    required String nilai,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: Icon(icon),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade600,
            ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          nilai.trim().isEmpty ? '-' : nilai,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
      ),
    );
  }

  Widget _buildFieldTanpaGaris({
    required TextEditingController controller,
    required IconData icon,
    required String label,
    String? hintText,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        filled: true,
        fillColor: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.45),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = UserSession.currentUser;
    final inisial = (user != null && user.nama.isNotEmpty)
        ? user.nama[0].toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Pengguna'),
        actions: [
          if (user != null)
            _isEditing
                ? TextButton.icon(
                    onPressed: _isSaving ? null : _batalEdit,
                    icon: const Icon(Icons.close),
                    label: const Text('Batal'),
                  )
                : TextButton.icon(
                    onPressed: _mulaiEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit Profil'),
                  ),
        ],
      ),
      drawer: const Sidebar(currentPage: 'Profil'),
      body: user == null
          ? const Center(
              child: Text('Data profil tidak ditemukan. Silakan login ulang.'),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer,
                      child: Text(
                        inisial,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.nama,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  if (!_isEditing) ...[
                    _buildItemTampil(
                      icon: Icons.person_outline,
                      label: 'Nama Lengkap',
                      nilai: user.nama,
                    ),
                    _buildItemTampil(
                      icon: Icons.phone_outlined,
                      label: 'Nomor HP',
                      nilai: user.noHp,
                    ),
                    _buildItemTampil(
                      icon: Icons.work_outline,
                      label: 'Status / Pekerjaan',
                      nilai: user.pekerjaan,
                    ),
                  ] else ...[
                    _buildFieldTanpaGaris(
                      controller: _namaController,
                      icon: Icons.person_outline,
                      label: 'Nama Lengkap',
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Nama tidak boleh kosong'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    _buildFieldTanpaGaris(
                      controller: _emailController,
                      icon: Icons.email_outlined,
                      label: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email tidak boleh kosong';
                        }
                        if (!value.contains('@')) {
                          return 'Masukkan email yang valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildFieldTanpaGaris(
                      controller: _noHpController,
                      icon: Icons.phone_outlined,
                      label: 'Nomor HP',
                      hintText: 'Masukkan nomor HP',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _buildFieldTanpaGaris(
                      controller: _pekerjaanController,
                      icon: Icons.work_outline,
                      label: 'Status / Pekerjaan',
                      hintText: 'Contoh: Mahasiswa',
                    ),
                    const SizedBox(height: 12),
                    _buildFieldTanpaGaris(
                      controller: _passwordController,
                      icon: Icons.lock_outline,
                      label: 'Password',
                      obscureText: _sembunyikanPassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _sembunyikanPassword = !_sembunyikanPassword;
                          });
                        },
                        icon: Icon(
                          _sembunyikanPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      validator: (value) =>
                          value == null || value.length < 6
                              ? 'Password minimal 6 karakter'
                              : null,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _simpanProfil,
                      icon: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: const Text('Simpan Perubahan'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}