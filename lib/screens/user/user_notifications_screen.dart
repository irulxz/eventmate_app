import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/state_views.dart';

/// Halaman Notifikasi untuk User (tandai satu atau semua sudah dibaca).
class UserNotificationsScreen extends StatefulWidget {
  const UserNotificationsScreen({super.key});

  @override
  State<UserNotificationsScreen> createState() =>
      _UserNotificationsScreenState();
}

class _UserNotificationsScreenState extends State<UserNotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadInitial();
    });
  }

  Future<void> _markAll(NotificationProvider prov) async {
    final msg = await prov.markAllAsRead();
    if (!mounted || msg == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      visualDensity: VisualDensity.compact,
                      selected: prov.isReadFilter == null,
                      onSelected: (_) => prov.setFilter(null),
                    ),
                    ChoiceChip(
                      label: const Text('Belum Dibaca'),
                      visualDensity: VisualDensity.compact,
                      selected: prov.isReadFilter == 0,
                      onSelected: (_) => prov.setFilter(0),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: prov.notifications.isEmpty
                      ? null
                      : () => _markAll(prov),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.done_all, size: 18),
                  label: const Text('Baca Semua'),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: _buildBody(prov)),
      ],
    );
  }

  Widget _buildBody(NotificationProvider prov) {
    if (prov.isLoading && prov.notifications.isEmpty) {
      return const LoadingView();
    }

    if (prov.errorMessage != null && prov.notifications.isEmpty) {
      return ErrorView(
        message: prov.errorMessage!,
        onRetry: prov.loadInitial,
      );
    }

    if (prov.notifications.isEmpty) {
      return RefreshIndicator(
        onRefresh: prov.loadInitial,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(
              title: 'Belum ada notifikasi',
              icon: Icons.notifications_none,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: prov.loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: prov.notifications.length + (prov.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= prov.notifications.length) {
            return Center(
              child: prov.isLoadingMore
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    )
                  : OutlinedButton(
                      onPressed: prov.loadMore,
                      child: const Text('Muat Lebih Banyak'),
                    ),
            );
          }

          final notif = prov.notifications[index];
          final unread = !notif.isRead;

          return Card(
            color: unread ? const Color(0xFFEFF6FF) : Colors.white,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              leading: Icon(
                unread
                    ? Icons.mark_email_unread_outlined
                    : Icons.drafts_outlined,
                color: unread
                    ? const Color(0xFF1D4ED8)
                    : const Color(0xFF94A3B8),
              ),
              title: Text(
                notif.title,
                style: TextStyle(
                  fontWeight: unread ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(notif.message),
                  const SizedBox(height: 6),
                  Text(
                    DateHelper.formatUtcToLocal(notif.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              trailing: unread
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1D4ED8),
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
              onTap: unread
                  ? () async {
                      final err = await prov.markAsRead(notif.id);
                      if (err != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err)),
                        );
                      }
                    }
                  : null,
            ),
          );
        },
      ),
    );
  }
}
