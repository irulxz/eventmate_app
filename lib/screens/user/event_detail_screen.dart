import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../config/date_helper.dart';
import '../../models/item.dart';
import '../../providers/item_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_dashboard_provider.dart';
import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/item_service.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';

/// Halaman Detail Kegiatan + formulir pendaftaran peserta.
class EventDetailScreen extends StatefulWidget {
  final int itemId;

  const EventDetailScreen({super.key, required this.itemId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final _notesController = TextEditingController();
  Item? _item;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final service = ItemService(apiClient: context.read<ApiClient>());
      final item = await service.getItemDetail(widget.itemId);
      if (!mounted) return;
      setState(() {
        _item = item;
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

  /// Mengecek aturan bisnis pendaftaran di UI:
  /// status = open, remaining_quota > 0, dan hari ini belum melewati registration_deadline.
  String? _disabledReason(Item item) {
    if (item.status.toLowerCase() != 'open') {
      return 'Pendaftaran tidak tersedia karena status kegiatan "${item.status}".';
    }
    final quotaLeft = item.remainingQuota ?? item.quota;
    if (quotaLeft <= 0) {
      return 'Kuota peserta untuk kegiatan ini sudah habis.';
    }
    if (DateHelper.isDeadlinePassed(item.registrationDeadline)) {
      return 'Batas waktu pendaftaran sudah berakhir (${DateHelper.formatShortDate(item.registrationDeadline)}).';
    }
    return null;
  }

  Future<void> _submitRegistration(Item item) async {
    final txProvider = context.read<TransactionProvider>();
    final created = await txProvider.registerEvent(
      itemId: item.id,
      notes: _notesController.text,
    );

    if (!mounted) return;

    if (created != null) {
      _notesController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pendaftaran berhasil! Kode: ${created.registrationCode}',
          ),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
      await _loadDetail();
      if (mounted) {
        txProvider.loadInitial();
        context.read<UserDashboardProvider>().loadDashboard();
        context.read<ItemProvider>().loadInitial();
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
      appBar: AppBar(title: const Text('Detail Kegiatan')),
      body: _isLoading
          ? const LoadingView()
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadDetail)
              : _item == null
                  ? const EmptyView(title: 'Kegiatan tidak ditemukan')
                  : RefreshIndicator(
                      onRefresh: _loadDetail,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildPoster(_item!),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              if (_item!.category != null) ...[
                                Chip(
                                  label: Text(_item!.category!.name),
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 8),
                              ],
                              StatusBadge.event(_item!.status),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _item!.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildInfoCard(_item!),
                          if (_item!.description != null &&
                              _item!.description!.trim().isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Deskripsi Kegiatan',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _item!.description!,
                                      style: const TextStyle(
                                        height: 1.5,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _buildRegistrationBox(_item!, txProvider),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildPoster(Item item) {
    final posterUrl = ApiConfig.imageUrl(item.poster);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: posterUrl != null
            ? Image.network(
                posterUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _posterFallback(),
              )
            : _posterFallback(),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: const Color(0xFFE2E8F0),
      child: const Center(
        child: Icon(Icons.image_outlined, size: 48, color: Color(0xFF94A3B8)),
      ),
    );
  }

  Widget _buildInfoCard(Item item) {
    final timeText = item.endTime != null && item.endTime!.isNotEmpty
        ? '${DateHelper.formatTime(item.startTime)} - ${DateHelper.formatTime(item.endTime)} WIB'
        : '${DateHelper.formatTime(item.startTime)} WIB';
    final quotaLeft = item.remainingQuota ?? item.quota;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _InfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'Tanggal',
              value: DateHelper.formatDateOnly(item.eventDate),
            ),
            const Divider(height: 20),
            _InfoRow(
              icon: Icons.access_time_outlined,
              label: 'Waktu',
              value: timeText,
            ),
            const Divider(height: 20),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Lokasi',
              value: item.location,
            ),
            if (item.speaker != null && item.speaker!.trim().isNotEmpty) ...[
              const Divider(height: 20),
              _InfoRow(
                icon: Icons.mic_none_outlined,
                label: 'Pembicara',
                value: item.speaker!,
              ),
            ],
            const Divider(height: 20),
            _InfoRow(
              icon: Icons.people_outline,
              label: 'Kuota',
              value: '$quotaLeft tersisa dari ${item.quota} peserta',
            ),
            const Divider(height: 20),
            _InfoRow(
              icon: Icons.event_busy_outlined,
              label: 'Batas Daftar',
              value: DateHelper.formatDateOnly(item.registrationDeadline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegistrationBox(Item item, TransactionProvider txProvider) {
    final reason = _disabledReason(item);
    final isAllowed = reason == null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pendaftaran Kegiatan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (isAllowed) ...[
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan Peserta (opsional)',
                  hintText: 'Contoh: Motivasi atau kebutuhan khusus',
                ),
              ),
              const SizedBox(height: 14),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  reason,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton(
              onPressed: (!isAllowed || txProvider.isSubmitting)
                  ? null
                  : () => _submitRegistration(item),
              child: txProvider.isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Daftar Kegiatan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 10),
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}
