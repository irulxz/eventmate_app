import 'package:flutter/material.dart';

import 'admin_attendance_screen.dart';
import 'admin_broadcast_screen.dart';
import 'admin_categories_screen.dart';

/// Halaman Menu Lainnya untuk Admin (Kelola Kategori, Kelola Kehadiran, Kirim Notifikasi).
class AdminMoreScreen extends StatelessWidget {
  const AdminMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('Kelola Kategori'),
                subtitle: const Text('Tambah, ubah, dan hapus kategori kegiatan'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AdminCategoriesScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.how_to_reg_outlined),
                title: const Text('Kelola Kehadiran'),
                subtitle: const Text('Tandai hadir atau tidak hadir per kegiatan'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AdminAttendanceScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.campaign_outlined),
                title: const Text('Kirim Notifikasi'),
                subtitle: const Text(
                  'Siarkan pengumuman ke semua user atau peserta kegiatan',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AdminBroadcastScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
