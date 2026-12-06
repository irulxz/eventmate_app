import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../config/form_validators.dart';
import '../providers/admin_dashboard_provider.dart';
import '../providers/admin_transaction_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/user_dashboard_provider.dart';
import '../widgets/user_avatar.dart';
import 'auth/login_screen.dart';

/// Halaman Profil (dipakai bersama oleh User dan Admin) untuk melihat/ubah profil, ganti avatar, dan keluar.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nimController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedAvatarPath;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _syncFields();
  }

  void _syncFields() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      _nameController.text = user.name;
      _phoneController.text = user.phone ?? '';
      _nimController.text = user.nim ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _nimController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _selectedAvatarPath = picked.path);
    }
  }

  Future<void> _confirmDeleteAvatar() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto Profil'),
        content: const Text('Yakin ingin menghapus foto avatar Anda?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final profileProv = context.read<ProfileProvider>();
    final updated = await profileProv.deleteAvatar();
    if (!mounted) return;

    if (updated != null) {
      context.read<AuthProvider>().updateUser(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Avatar profil berhasil dihapus'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
    } else if (profileProv.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(profileProv.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    final profileProv = context.read<ProfileProvider>();
    profileProv.clearErrors();

    if (!_formKey.currentState!.validate()) return;

    final updated = await profileProv.updateProfile(
      name: _nameController.text,
      phone: _phoneController.text,
      nim: _nimController.text,
      password: _passwordController.text,
      avatarPath: _selectedAvatarPath,
    );

    if (!mounted) return;

    if (updated != null) {
      context.read<AuthProvider>().updateUser(updated);
      setState(() {
        _selectedAvatarPath = null;
        _passwordController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
    } else if (profileProv.fieldErrors.isEmpty &&
        profileProv.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(profileProv.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    context.read<UserDashboardProvider>().reset();
    context.read<TransactionProvider>().reset();
    context.read<NotificationProvider>().reset();
    context.read<AdminDashboardProvider>().reset();
    context.read<AdminTransactionProvider>().reset();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final profileProv = context.watch<ProfileProvider>();

    if (user == null) {
      return const SizedBox.shrink();
    }

    return RefreshIndicator(
      onRefresh: () async {
        await context.read<AuthProvider>().checkSession();
        if (mounted) _syncFields();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      UserAvatar(
                        name: user.name,
                        avatarPath: user.avatar,
                        localFilePath: _selectedAvatarPath,
                        radius: 44,
                      ),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: Colors.white,
                          ),
                          onPressed: _pickAvatar,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 6),
                  Chip(
                    label: Text(
                      user.isAdmin ? 'Administrator' : 'Peserta',
                      style: const TextStyle(fontSize: 12),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (_selectedAvatarPath != null) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: profileProv.isLoading
                          ? null
                          : () => setState(() => _selectedAvatarPath = null),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Batalkan Pilihan Foto'),
                    ),
                  ] else if (user.avatar != null &&
                      user.avatar!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed:
                          profileProv.isLoading ? null : _confirmDeleteAvatar,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Color(0xFFDC2626),
                      ),
                      label: const Text(
                        'Hapus Foto Profil',
                        style: TextStyle(color: Color(0xFFDC2626)),
                      ),
                    ),
                  ],
                  if (profileProv.fieldError('avatar') != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      profileProv.fieldError('avatar')!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Ubah Profil',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Lengkap *',
                        errorText: profileProv.fieldError('name'),
                      ),
                      validator: (val) =>
                          FormValidators.requiredField(val, 'Nama lengkap'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nimController,
                      decoration: InputDecoration(
                        labelText: 'NIM',
                        errorText: profileProv.fieldError('nim'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Nomor HP / WhatsApp',
                        errorText: profileProv.fieldError('phone'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password Baru (kosongkan jika tidak diubah)',
                        errorText: profileProv.fieldError('password'),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                      ),
                      validator: (val) =>
                          FormValidators.password(val, required: false),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: profileProv.isLoading ? null : _saveProfile,
                      child: profileProv.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Simpan Perubahan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout, color: Color(0xFFDC2626)),
            label: const Text(
              'Keluar dari Akun',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFDC2626)),
            ),
          ),
        ],
      ),
    );
  }
}
