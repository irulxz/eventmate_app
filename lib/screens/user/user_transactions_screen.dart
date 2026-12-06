import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'transaction_detail_screen.dart';

/// Halaman Riwayat & Status Pendaftaran untuk User.
class UserTransactionsScreen extends StatefulWidget {
  const UserTransactionsScreen({super.key});

  @override
  State<UserTransactionsScreen> createState() => _UserTransactionsScreenState();
}

class _UserTransactionsScreenState extends State<UserTransactionsScreen> {
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadInitial();
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TransactionProvider>();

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
              hintText: 'Cari kode pendaftaran (mis. EVT-...)',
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
    TransactionProvider prov, {
    required String label,
    required String? value,
  }) {
    final selected = prov.statusFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        prov.setFilters(status: value, clearStatus: value == null);
      },
    );
  }

  Widget _buildBody(TransactionProvider prov) {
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
            EmptyView(
              title: 'Belum ada riwayat pendaftaran',
              subtitle: 'Daftar kegiatan terlebih dahulu untuk melihat riwayat.',
            ),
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
          final firstDetail = tx.details.isNotEmpty ? tx.details.first : null;
          final eventTitle =
              firstDetail?.item?.title ?? 'Pendaftaran #${tx.id}';

          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        TransactionDetailScreen(transactionId: tx.id),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tx.registrationCode,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                        StatusBadge.registration(tx.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      eventTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Didaftarkan: ${DateHelper.formatUtcToLocal(tx.registeredAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    if (tx.status == 'approved' && firstDetail != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Text(
                            'Kehadiran: ',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          StatusBadge.attendance(firstDetail.attendanceStatus),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
