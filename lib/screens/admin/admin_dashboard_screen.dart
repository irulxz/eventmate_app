import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'admin_transaction_detail_screen.dart';

/// Halaman Dashboard untuk role Admin.
class AdminDashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;

  const AdminDashboardScreen({super.key, required this.onSwitchTab});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<AdminDashboardProvider>();

    if (dash.isLoading && dash.upcomingEvents.isEmpty && dash.totalEvents == 0) {
      return const LoadingView();
    }

    if (dash.errorMessage != null &&
        dash.upcomingEvents.isEmpty &&
        dash.totalEvents == 0) {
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
          const Text(
            'Ringkasan Sistem',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              _StatCard(
                label: 'Total Kegiatan',
                value: dash.totalEvents.toString(),
                color: const Color(0xFF1D4ED8),
                icon: Icons.event_note,
              ),
              _StatCard(
                label: 'Menunggu Verifikasi',
                value: dash.pendingRegistrations.toString(),
                color: const Color(0xFFD97706),
                icon: Icons.hourglass_top,
              ),
              _StatCard(
                label: 'Pendaftaran Disetujui',
                value: dash.approvedRegistrations.toString(),
                color: const Color(0xFF15803D),
                icon: Icons.check_circle_outline,
              ),
              _StatCard(
                label: 'Kegiatan Dibuka',
                value: dash.openEvents.toString(),
                color: const Color(0xFF0F766E),
                icon: Icons.lock_open,
              ),
              _StatCard(
                label: 'Kegiatan Selesai',
                value: dash.finishedEvents.toString(),
                color: const Color(0xFF475569),
                icon: Icons.task_alt,
              ),
              _StatCard(
                label: 'Total Peserta',
                value: dash.totalParticipants.toString(),
                color: const Color(0xFF7C3AED),
                icon: Icons.groups_outlined,
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pendaftaran Terbaru',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => widget.onSwitchTab(2),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          if (dash.recentRegistrations.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Belum ada pendaftaran terbaru.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else
            ...dash.recentRegistrations.map((tx) {
              final eventTitle = tx.details.isNotEmpty
                  ? (tx.details.first.item?.title ?? 'Kegiatan')
                  : 'Kegiatan';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    tx.user?.name ?? 'Peserta',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '$eventTitle\nKode: ${tx.registrationCode}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: StatusBadge.registration(tx.status),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            AdminTransactionDetailScreen(transactionId: tx.id),
                      ),
                    );
                  },
                ),
              );
            }),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kegiatan Mendatang',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => widget.onSwitchTab(1),
                child: const Text('Kelola'),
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
            ...dash.upcomingEvents.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${item.category?.name ?? '-'} • ${DateHelper.formatShortDate(item.eventDate)}',
                  ),
                  trailing: StatusBadge.event(item.status),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
