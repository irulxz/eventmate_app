import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_dashboard_provider.dart';
import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/transaction_service.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';

/// Halaman Detail Pendaftaran milik peserta, termasuk tombol Batalkan.
class TransactionDetailScreen extends StatefulWidget {
  final int transactionId;

  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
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

  Future<void> _cancelRegistration(Transaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Pendaftaran'),
        content: Text(
          'Yakin ingin membatalkan pendaftaran ${tx.registrationCode}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final txProvider = context.read<TransactionProvider>();
    final updated = await txProvider.cancelTransaction(tx.id);

    if (!mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pendaftaran berhasil dibatalkan'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
      await _loadDetail();
      if (mounted) {
        context.read<UserDashboardProvider>().loadDashboard();
      }
    } else if (txProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(txProvider.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pendaftaran')),
      body: _isLoading
          ? const LoadingView()
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadDetail)
              : _transaction == null
                  ? const EmptyView(title: 'Data pendaftaran tidak ditemukan')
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
                                  _detailLine(
                                    'Tanggal Daftar',
                                    DateHelper.formatUtcToLocal(
                                      _transaction!.registeredAt,
                                    ),
                                  ),
                                  if (_transaction!.notes != null &&
                                      _transaction!.notes!.isNotEmpty)
                                    _detailLine(
                                      'Catatan Anda',
                                      _transaction!.notes!,
                                    ),
                                  if (_transaction!.adminNote != null &&
                                      _transaction!.adminNote!.isNotEmpty)
                                    _detailLine(
                                      'Catatan Admin',
                                      _transaction!.adminNote!,
                                    ),
                                  if (_transaction!.verifiedAt != null)
                                    _detailLine(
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
                            (detail) => Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      detail.item?.title ??
                                          'Kegiatan #${detail.itemId}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        const Text(
                                          'Status Kehadiran: ',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        StatusBadge.attendance(
                                          detail.attendanceStatus,
                                        ),
                                      ],
                                    ),
                                    if (detail.checkinAt != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        'Waktu Check-in: ${DateHelper.formatUtcToLocal(detail.checkinAt)}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_transaction!.status != 'rejected' &&
                              _transaction!.status != 'cancelled') ...[
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: txProvider.isSubmitting
                                  ? null
                                  : () => _cancelRegistration(_transaction!),
                              icon: const Icon(
                                Icons.cancel_outlined,
                                color: Color(0xFFDC2626),
                              ),
                              label: txProvider.isSubmitting
                                  ? const Text('Memproses...')
                                  : const Text(
                                      'Batalkan Pendaftaran',
                                      style: TextStyle(color: Color(0xFFDC2626)),
                                    ),
                              style: OutlinedButton.styleFrom(
                                side:
                                    const BorderSide(color: Color(0xFFDC2626)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
    );
  }

  Widget _detailLine(String label, String value) {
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
