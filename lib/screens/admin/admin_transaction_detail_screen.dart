import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../config/form_validators.dart';
import '../../models/transaction.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../providers/admin_transaction_provider.dart';
import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/notification_service.dart';
import '../../services/transaction_service.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';

/// Halaman Detail Pendaftaran untuk Admin: Setujui/Tolak dan Kirim Notifikasi ke Peserta.
class AdminTransactionDetailScreen extends StatefulWidget {
  final int transactionId;

  const AdminTransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  @override
  State<AdminTransactionDetailScreen> createState() =>
      _AdminTransactionDetailScreenState();
}

class _AdminTransactionDetailScreenState
    extends State<AdminTransactionDetailScreen> {
  Transaction? _transaction;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final service = TransactionService(apiClient: context.read<ApiClient>());
      final tx = await service.getTransactionDetail(widget.transactionId);
      if (!mounted) return;
      setState(() {
        _transaction = tx;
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

  Future<void> _verify(Transaction tx, {required bool approve}) async {
    final formKey = GlobalKey<FormState>();
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Setujui Pendaftaran' : 'Tolak Pendaftaran'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                approve
                    ? 'Setujui pendaftaran ${tx.registrationCode}?'
                    : 'Masukkan alasan penolakan untuk ${tx.registrationCode}:',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: approve
                      ? 'Catatan Admin (opsional)'
                      : 'Alasan Penolakan *',
                ),
                validator: approve
                    ? null
                    : (val) =>
                        FormValidators.requiredField(val, 'Alasan penolakan'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  approve ? const Color(0xFF15803D) : const Color(0xFFDC2626),
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(true);
            },
            child: Text(approve ? 'Setujui' : 'Tolak'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final prov = context.read<AdminTransactionProvider>();
    final updated = await prov.verifyTransaction(
      id: tx.id,
      status: approve ? 'approved' : 'rejected',
      adminNote: noteController.text,
    );

    if (!mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'Pendaftaran disetujui' : 'Pendaftaran ditolak',
          ),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
      await _loadDetail();
      if (mounted) {
        context.read<AdminDashboardProvider>().loadDashboard();
      }
    } else if (prov.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(prov.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  /// Mengirim notifikasi langsung ke peserta pemilik transaksi ini (user_id).
  Future<void> _sendNotificationToUser(Transaction tx) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final msgController = TextEditingController();
    bool sending = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Kirim Notifikasi ke ${tx.user?.name ?? 'Peserta'}'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Judul *'),
                  validator: (val) => FormValidators.requiredField(val, 'Judul'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: msgController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Pesan *'),
                  validator: (val) => FormValidators.requiredField(val, 'Pesan'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: sending
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => sending = true);
                      try {
                        final notifService = NotificationService(
                          apiClient: context.read<ApiClient>(),
                        );
                        final resultMsg = await notifService.broadcast(
                          title: titleController.text,
                          message: msgController.text,
                          userId: tx.userId,
                          itemId: tx.details.isNotEmpty
                              ? tx.details.first.itemId
                              : null,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(resultMsg),
                              backgroundColor: const Color(0xFF15803D),
                            ),
                          );
                        }
                      } on ApiException catch (e) {
                        setDialogState(() => sending = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.message),
                              backgroundColor:
                                  Theme.of(context).colorScheme.error,
                            ),
                          );
                        }
                      }
                    },
              child: Text(sending ? 'Mengirim...' : 'Kirim'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminTransactionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pendaftaran')),
      body: _isLoading
          ? const LoadingView()
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadDetail)
              : _transaction == null
                  ? const EmptyView(title: 'Data tidak ditemukan')
                  : RefreshIndicator(
                      onRefresh: _loadDetail,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _transaction!.registrationCode,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      StatusBadge.registration(
                                        _transaction!.status,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _row(
                                    'Peserta',
                                    _transaction!.user?.name ??
                                        'User #${_transaction!.userId}',
                                  ),
                                  if (_transaction!.user?.nim != null)
                                    _row('NIM', _transaction!.user!.nim!),
                                  _row(
                                    'Waktu Daftar',
                                    DateHelper.formatUtcToLocal(
                                      _transaction!.registeredAt,
                                    ),
                                  ),
                                  if (_transaction!.notes != null &&
                                      _transaction!.notes!.isNotEmpty)
                                    _row('Catatan Peserta', _transaction!.notes!),
                                  if (_transaction!.adminNote != null &&
                                      _transaction!.adminNote!.isNotEmpty)
                                    _row(
                                      'Catatan Admin',
                                      _transaction!.adminNote!,
                                    ),
                                  if (_transaction!.verifiedAt != null)
                                    _row(
                                      'Diverifikasi',
                                      '${DateHelper.formatUtcToLocal(_transaction!.verifiedAt)}'
                                      '${_transaction!.verifier != null ? ' oleh ${_transaction!.verifier!.name}' : ''}',
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ..._transaction!.details.map(
                            (d) => Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                title: Text(
                                  d.item?.title ?? 'Kegiatan #${d.itemId}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    children: [
                                      const Text('Kehadiran: '),
                                      StatusBadge.attendance(
                                        d.attendanceStatus,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_transaction!.status == 'pending') ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: prov.isSubmitting
                                        ? null
                                        : () => _verify(
                                              _transaction!,
                                              approve: false,
                                            ),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: Color(0xFFDC2626),
                                      ),
                                      foregroundColor: const Color(0xFFDC2626),
                                    ),
                                    child: const Text('Tolak'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: prov.isSubmitting
                                        ? null
                                        : () => _verify(
                                              _transaction!,
                                              approve: true,
                                            ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF15803D),
                                    ),
                                    child: const Text('Setujui'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _sendNotificationToUser(_transaction!),
                            icon: const Icon(Icons.notifications_outlined),
                            label: const Text('Kirim Notifikasi ke Peserta Ini'),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
            ),
          ),
        ],
      ),
    );
  }
}
