import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../providers/admin_item_provider.dart';
import '../../providers/admin_transaction_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'admin_transaction_detail_screen.dart';

/// Halaman Daftar Pendaftar (filter status, kegiatan, kode) untuk Admin.
class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() =>
      _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen> {
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final txProv = context.read<AdminTransactionProvider>();
      final itemProv = context.read<AdminItemProvider>();
      if (itemProv.items.isEmpty && !itemProv.isLoading) {
        itemProv.loadInitial();
      }
      if (txProv.transactions.isEmpty && !txProv.isLoading) {
        txProv.loadInitial();
      }
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminTransactionProvider>();
    final itemProv = context.watch<AdminItemProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _codeController,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (val) => prov.setFilters(registrationCode: val),
            decoration: InputDecoration(
              hintText: 'Cari kode pendaftaran...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _codeController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _codeController.clear();
                        prov.setFilters(registrationCode: '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        if (itemProv.items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<int?>(
              initialValue: itemProv.items.any((i) => i.id == prov.itemIdFilter)
                  ? prov.itemIdFilter
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter Kegiatan',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Semua Kegiatan'),
                ),
                ...itemProv.items.map(
                  (item) => DropdownMenuItem<int?>(
                    value: item.id,
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (val) {
                prov.setFilters(itemId: val, clearItem: val == null);
              },
            ),
          ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _statusChip(prov, label: 'Semua', value: null),
              const SizedBox(width: 8),
              _statusChip(prov, label: 'Menunggu', value: 'pending'),
              const SizedBox(width: 8),
              _statusChip(prov, label: 'Disetujui', value: 'approved'),
              const SizedBox(width: 8),
              _statusChip(prov, label: 'Ditolak', value: 'rejected'),
              const SizedBox(width: 8),
              _statusChip(prov, label: 'Dibatalkan', value: 'cancelled'),
            ],
          ),
        ),
        Expanded(child: _buildBody(prov)),
      ],
    );
  }

  Widget _statusChip(
    AdminTransactionProvider prov, {
    required String label,
    required String? value,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: prov.statusFilter == value,
      onSelected: (_) =>
          prov.setFilters(status: value, clearStatus: value == null),
    );
  }

  Widget _buildBody(AdminTransactionProvider prov) {
    if (prov.isLoading && prov.transactions.isEmpty) {
      return const LoadingView();
    }

    if (prov.errorMessage != null && prov.transactions.isEmpty) {
      return ErrorView(
        message: prov.errorMessage!,
        onRetry: prov.loadInitial,
      );
    }

    if (prov.transactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: prov.loadInitial,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(title: 'Belum ada data pendaftar'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: prov.loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: prov.transactions.length + (prov.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= prov.transactions.length) {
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

          final tx = prov.transactions[index];
          final eventTitle = tx.details.isNotEmpty
              ? (tx.details.first.item?.title ?? 'Kegiatan')
              : 'Kegiatan';

          return Card(
            child: ListTile(
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      tx.user?.name ?? 'Peserta #${tx.userId}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  StatusBadge.registration(tx.status),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '$eventTitle\nKode: ${tx.registrationCode} • ${DateHelper.formatUtcToLocal(tx.registeredAt)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              isThreeLine: true,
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
        },
      ),
    );
  }
}
