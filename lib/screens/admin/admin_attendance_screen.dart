import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item.dart';
import '../../models/transaction.dart';
import '../../providers/admin_item_provider.dart';
import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/transaction_service.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';

/// Halaman Kelola Kehadiran Peserta per Kegiatan untuk Admin.
class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  int? _selectedItemId;
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  String? _errorMessage;
  int? _updatingDetailId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final itemProv = context.read<AdminItemProvider>();
      if (itemProv.items.isEmpty && !itemProv.isLoading) {
        itemProv.loadInitial();
      }
    });
  }

  Future<void> _loadParticipants(int itemId) async {
    setState(() {
      _selectedItemId = itemId;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = TransactionService(apiClient: context.read<ApiClient>());
      final res = await service.getTransactions(itemId: itemId, perPage: 50);
      if (!mounted) return;
      setState(() {
        _transactions = res.data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _updateAttendance({
    required int detailId,
    required String status,
  }) async {
    setState(() => _updatingDetailId = detailId);
    try {
      final service = TransactionService(apiClient: context.read<ApiClient>());
      await service.updateAttendance(
        detailId: detailId,
        attendanceStatus: status,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status kehadiran diperbarui'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
      if (_selectedItemId != null) {
        await _loadParticipants(_selectedItemId!);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _updatingDetailId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<AdminItemProvider>().items;

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kehadiran')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<int>(
              initialValue: items.any((i) => i.id == _selectedItemId)
                  ? _selectedItemId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pilih Kegiatan',
              ),
              items: items
                  .map(
                    (Item item) => DropdownMenuItem<int>(
                      value: item.id,
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) _loadParticipants(val);
              },
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_selectedItemId == null) {
      return const EmptyView(
        title: 'Pilih kegiatan terlebih dahulu',
        subtitle: 'Daftar peserta akan ditampilkan di sini.',
        icon: Icons.how_to_reg_outlined,
      );
    }

    if (_isLoading) return const LoadingView();

    if (_errorMessage != null) {
      return ErrorView(
        message: _errorMessage!,
        onRetry: () => _loadParticipants(_selectedItemId!),
      );
    }

    if (_transactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadParticipants(_selectedItemId!),
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(title: 'Belum ada pendaftar pada kegiatan ini'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadParticipants(_selectedItemId!),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        itemCount: _transactions.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final tx = _transactions[index];
          final detail = tx.details.isNotEmpty ? tx.details.first : null;
          final isApproved = tx.status == 'approved';

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tx.user?.name ?? 'Peserta #${tx.userId}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      StatusBadge.registration(tx.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kode: ${tx.registrationCode}${tx.user?.nim != null ? ' • NIM ${tx.user!.nim}' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text(
                          'Kehadiran: ',
                          style: TextStyle(fontSize: 13),
                        ),
                        StatusBadge.attendance(detail.attendanceStatus),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Kontrol kehadiran hanya aktif jika status pendaftaran approved.
                    Wrap(
                      spacing: 8,
                      children: [
                        _attendanceButton(
                          detailId: detail.id,
                          label: 'Hadir',
                          value: 'hadir',
                          current: detail.attendanceStatus,
                          enabled: isApproved && _updatingDetailId != detail.id,
                        ),
                        _attendanceButton(
                          detailId: detail.id,
                          label: 'Tidak Hadir',
                          value: 'tidak_hadir',
                          current: detail.attendanceStatus,
                          enabled: isApproved && _updatingDetailId != detail.id,
                        ),
                        _attendanceButton(
                          detailId: detail.id,
                          label: 'Belum Hadir',
                          value: 'belum_hadir',
                          current: detail.attendanceStatus,
                          enabled: isApproved && _updatingDetailId != detail.id,
                        ),
                      ],
                    ),
                    if (!isApproved)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Kehadiran hanya bisa diubah untuk pendaftaran berstatus Disetujui.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _attendanceButton({
    required int detailId,
    required String label,
    required String value,
    required String current,
    required bool enabled,
  }) {
    final selected = current == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: enabled
          ? (_) => _updateAttendance(detailId: detailId, status: value)
          : null,
    );
  }
}
