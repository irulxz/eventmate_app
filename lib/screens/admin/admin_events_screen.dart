import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../models/item.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../providers/admin_item_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'admin_event_form_screen.dart';

/// Halaman Kelola Kegiatan (daftar, cari, filter, tambah, ubah, hapus) untuk Admin.
class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<AdminItemProvider>();
      if (prov.items.isEmpty && !prov.isLoading) {
        prov.loadInitial();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kegiatan'),
        content: Text('Yakin ingin menghapus kegiatan "${item.title}"?'),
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
    final prov = context.read<AdminItemProvider>();
    final msg = await prov.deleteItem(item.id);
    if (!mounted) return;

    if (msg != null) {
      context.read<AdminDashboardProvider>().loadDashboard();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } else if (prov.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(prov.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminItemProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AdminEventFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (val) => prov.setFilters(search: val),
              decoration: InputDecoration(
                hintText: 'Cari kegiatan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          prov.setFilters(search: '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _statusChip(prov, label: 'Semua', value: null),
                const SizedBox(width: 8),
                _statusChip(prov, label: 'Dibuka', value: 'open'),
                const SizedBox(width: 8),
                _statusChip(prov, label: 'Draf', value: 'draft'),
                const SizedBox(width: 8),
                _statusChip(prov, label: 'Ditutup', value: 'closed'),
                const SizedBox(width: 8),
                _statusChip(prov, label: 'Selesai', value: 'finished'),
              ],
            ),
          ),
          Expanded(child: _buildBody(prov)),
        ],
      ),
    );
  }

  Widget _statusChip(
    AdminItemProvider prov, {
    required String label,
    required String? value,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: prov.status == value,
      onSelected: (_) => prov.setFilters(status: value, clearStatus: value == null),
    );
  }

  Widget _buildBody(AdminItemProvider prov) {
    if (prov.isLoading && prov.items.isEmpty) {
      return const LoadingView();
    }

    if (prov.errorMessage != null && prov.items.isEmpty) {
      return ErrorView(
        message: prov.errorMessage!,
        onRetry: prov.loadInitial,
      );
    }

    if (prov.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: prov.loadInitial,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(title: 'Belum ada kegiatan'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: prov.loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        itemCount: prov.items.length + (prov.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= prov.items.length) {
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

          final item = prov.items[index];
          return Card(
            child: ListTile(
              title: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${DateHelper.formatShortDate(item.eventDate)} • Kuota ${item.remainingQuota ?? item.quota}/${item.quota}',
                    ),
                    const SizedBox(height: 6),
                    StatusBadge.event(item.status),
                  ],
                ),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AdminEventFormScreen(item: item),
                      ),
                    );
                  } else if (action == 'delete') {
                    _confirmDelete(item);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Hapus',
                      style: TextStyle(color: Color(0xFFDC2626)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
