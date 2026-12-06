import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/user_dashboard_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'event_detail_screen.dart';
import 'transaction_detail_screen.dart';

/// Halaman Beranda (Dashboard) untuk role User/Peserta.
class UserDashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;

  const UserDashboardScreen({super.key, required this.onSwitchTab});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserDashboardProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final dash = context.watch<UserDashboardProvider>();

    if (dash.isLoading && dash.upcomingEvents.isEmpty && dash.categories.isEmpty) {
      return const LoadingView();
    }

    if (dash.errorMessage != null && dash.upcomingEvents.isEmpty) {
      return ErrorView(
        message: dash.errorMessage!,
        onRetry: dash.loadDashboard,
      );
    }

    return RefreshIndicator(
      onRefresh: dash.loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Halo, ${user?.name ?? 'Peserta'}!',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Temukan dan ikuti kegiatan kampus terbaru',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
          if (dash.unreadNotifications > 0) ...[
            const SizedBox(height: 14),
            Card(
              color: const Color(0xFFEFF6FF),
              child: ListTile(
                leading: const Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF1D4ED8),
                ),
                title: Text(
                  'Anda memiliki ${dash.unreadNotifications} notifikasi belum dibaca',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => widget.onSwitchTab(3),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Kategori Kegiatan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (dash.categories.isEmpty)
            const Text(
              'Belum ada kategori.',
              style: TextStyle(color: Color(0xFF64748B)),
            )
          else
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: dash.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = dash.categories[index];
                  return ActionChip(
                    label: Text('${cat.name} (${cat.itemsCount ?? 0})'),
                    onPressed: () {
                      context
                          .read<ItemProvider>()
                          .applyFilters(categoryId: cat.id);
                      widget.onSwitchTab(1);
                    },
                  );
                },
              ),
            ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pendaftaran Aktif',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => widget.onSwitchTab(2),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          if (dash.activeRegistrations.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Belum ada pendaftaran aktif.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else
            ...dash.activeRegistrations.map((tx) {
              final title = tx.details.isNotEmpty
                  ? (tx.details.first.item?.title ?? 'Kegiatan')
                  : 'Pendaftaran';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Kode: ${tx.registrationCode}'),
                  trailing: StatusBadge.registration(tx.status),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            TransactionDetailScreen(transactionId: tx.id),
                      ),
                    );
                  },
                ),
              );
            }),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kegiatan Mendatang',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => widget.onSwitchTab(1),
                child: const Text('Jelajahi'),
              ),
            ],
          ),
          if (dash.upcomingEvents.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Belum ada kegiatan mendatang.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else
            ...dash.upcomingEvents.map((item) {
              final quotaLeft = item.remainingQuota ?? item.quota;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${DateHelper.formatShortDate(item.eventDate)} • Sisa kuota: $quotaLeft',
                  ),
                  trailing: StatusBadge.event(item.status),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EventDetailScreen(itemId: item.id),
                      ),
                    );
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}
