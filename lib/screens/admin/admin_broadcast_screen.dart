import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/form_validators.dart';
import '../../providers/admin_item_provider.dart';
import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/notification_service.dart';

/// Halaman Kirim / Broadcast Notifikasi untuk Admin.
/// Sasaran: Semua User atau Peserta Kegiatan Tertentu (item_id).
class AdminBroadcastScreen extends StatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  State<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends State<AdminBroadcastScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  bool _targetSpecificEvent = false;
  int? _selectedItemId;
  bool _isSubmitting = false;
  Map<String, List<String>> _fieldErrors = const {};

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

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String? _fieldError(String field) {
    final list = _fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  Future<void> _submit() async {
    setState(() => _fieldErrors = const {});
    if (!_formKey.currentState!.validate()) return;

    if (_targetSpecificEvent && _selectedItemId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kegiatan tujuan terlebih dahulu')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final service = NotificationService(apiClient: context.read<ApiClient>());
      final msg = await service.broadcast(
        title: _titleController.text,
        message: _messageController.text,
        itemId: _targetSpecificEvent ? _selectedItemId : null,
      );
      if (!mounted) return;
      _titleController.clear();
      _messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _fieldErrors = e.fieldErrors);
      if (e.fieldErrors.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<AdminItemProvider>().items;

    return Scaffold(
      appBar: AppBar(title: const Text('Kirim Notifikasi')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Sasaran Penerima',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            RadioGroup<bool>(
              groupValue: _targetSpecificEvent,
              onChanged: (val) {
                if (val != null) setState(() => _targetSpecificEvent = val);
              },
              child: const Column(
                children: [
                  RadioListTile<bool>(
                    value: false,
                    title: Text('Semua Pengguna (Peserta)'),
                    subtitle: Text(
                      'Mengirim pengumuman ke seluruh user terdaftar',
                    ),
                  ),
                  RadioListTile<bool>(
                    value: true,
                    title: Text('Peserta Kegiatan Tertentu'),
                    subtitle: Text(
                      'Mengirim ke semua peserta yang mendaftar pada kegiatan dipilih',
                    ),
                  ),
                ],
              ),
            ),
            if (_targetSpecificEvent) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: items.any((i) => i.id == _selectedItemId)
                    ? _selectedItemId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Pilih Kegiatan *',
                  errorText: _fieldError('item_id'),
                ),
                items: items
                    .map(
                      (item) => DropdownMenuItem<int>(
                        value: item.id,
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedItemId = val),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Judul Notifikasi *',
                errorText: _fieldError('title'),
              ),
              validator: (val) =>
                  FormValidators.requiredField(val, 'Judul notifikasi'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _messageController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Isi Pesan *',
                errorText: _fieldError('message'),
              ),
              validator: (val) =>
                  FormValidators.requiredField(val, 'Isi pesan'),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: const Icon(Icons.send),
              label: Text(_isSubmitting ? 'Mengirim...' : 'Kirim Notifikasi'),
            ),
          ],
        ),
      ),
    );
  }
}
