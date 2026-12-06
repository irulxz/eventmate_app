import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../config/date_helper.dart';
import '../../config/form_validators.dart';
import '../../models/item.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../providers/admin_item_provider.dart';

/// Halaman Form Tambah / Ubah Kegiatan + Upload Poster untuk Admin.
class AdminEventFormScreen extends StatefulWidget {
  final Item? item;

  const AdminEventFormScreen({super.key, this.item});

  @override
  State<AdminEventFormScreen> createState() => _AdminEventFormScreenState();
}

class _AdminEventFormScreenState extends State<AdminEventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _speakerController = TextEditingController();
  final _locationController = TextEditingController();
  final _quotaController = TextEditingController();

  int? _categoryId;
  String _status = 'open';
  DateTime? _eventDate;
  DateTime? _deadlineDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _posterPath;
  bool _hasExistingPoster = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final prov = context.read<AdminItemProvider>();
    prov.clearErrors();
    if (prov.categories.isEmpty) {
      prov.loadCategories();
    }

    if (_isEdit) {
      final item = widget.item!;
      _titleController.text = item.title;
      _descController.text = item.description ?? '';
      _speakerController.text = item.speaker ?? '';
      _locationController.text = item.location;
      _quotaController.text = item.quota.toString();
      _categoryId = item.categoryId;
      _status = item.status;
      _eventDate = DateHelper.parseDateOnly(item.eventDate);
      _deadlineDate = DateHelper.parseDateOnly(item.registrationDeadline);
      _startTime = _parseTimeOfDay(item.normalizedStartTime);
      _endTime = item.normalizedEndTime != null
          ? _parseTimeOfDay(item.normalizedEndTime!)
          : null;
      _hasExistingPoster =
          item.poster != null && item.poster!.trim().isNotEmpty;
    }
  }

  TimeOfDay? _parseTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  String _formatTimeOfDayColon(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _speakerController.dispose();
    _locationController.dispose();
    _quotaController.dispose();
    super.dispose();
  }

  Future<void> _pickPoster() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _posterPath = picked.path);
    }
  }

  Future<void> _confirmDeletePoster() async {
    if (!_isEdit) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Poster Kegiatan'),
        content: const Text(
          'Yakin ingin menghapus poster kegiatan ini dari server?',
        ),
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
    final updated = await prov.deletePoster(widget.item!.id);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _hasExistingPoster = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Poster kegiatan berhasil dihapus'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
    } else if (prov.errorMessage != null) {
      _showError(prov.errorMessage!);
    }
  }

  Future<void> _pickDate({required bool isDeadline}) async {
    final now = DateTime.now();
    final initial = isDeadline
        ? (_deadlineDate ?? _eventDate ?? now)
        : (_eventDate ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isDeadline) {
          _deadlineDate = picked;
        } else {
          _eventDate = picked;
        }
      });
    }
  }

  Future<void> _pickTime({required bool isEnd}) async {
    final initial = isEnd
        ? (_endTime ?? const TimeOfDay(hour: 12, minute: 0))
        : (_startTime ?? const TimeOfDay(hour: 9, minute: 0));
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        if (isEnd) {
          _endTime = picked;
        } else {
          _startTime = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final prov = context.read<AdminItemProvider>();
    prov.clearErrors();

    if (!_formKey.currentState!.validate()) return;

    if (_categoryId == null) {
      _showError('Kategori kegiatan wajib dipilih');
      return;
    }
    if (_eventDate == null || _deadlineDate == null) {
      _showError('Tanggal acara dan batas pendaftaran wajib dipilih');
      return;
    }
    if (_deadlineDate!.isAfter(_eventDate!)) {
      _showError('Batas pendaftaran tidak boleh melebihi tanggal acara');
      return;
    }
    if (_startTime == null) {
      _showError('Jam mulai wajib dipilih');
      return;
    }

    final quota = int.tryParse(_quotaController.text.trim()) ?? 0;
    final eventDateStr = DateHelper.toApiDate(_eventDate!);
    final deadlineStr = DateHelper.toApiDate(_deadlineDate!);
    final startTimeStr = _formatTimeOfDayColon(_startTime!);
    final endTimeStr =
        _endTime != null ? _formatTimeOfDayColon(_endTime!) : null;

    final ok = _isEdit
        ? await prov.updateItem(
            id: widget.item!.id,
            categoryId: _categoryId!,
            title: _titleController.text,
            description: _descController.text,
            speaker: _speakerController.text,
            location: _locationController.text,
            eventDate: eventDateStr,
            startTime: startTimeStr,
            endTime: endTimeStr,
            quota: quota,
            registrationDeadline: deadlineStr,
            status: _status,
            posterPath: _posterPath,
          )
        : await prov.createItem(
            categoryId: _categoryId!,
            title: _titleController.text,
            description: _descController.text,
            speaker: _speakerController.text,
            location: _locationController.text,
            eventDate: eventDateStr,
            startTime: startTimeStr,
            endTime: endTimeStr,
            quota: quota,
            registrationDeadline: deadlineStr,
            status: _status,
            posterPath: _posterPath,
          );

    if (!mounted) return;

    if (ok) {
      context.read<AdminDashboardProvider>().loadDashboard();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Kegiatan berhasil diperbarui'
                : 'Kegiatan berhasil dibuat',
          ),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
      Navigator.of(context).pop();
    } else if (prov.fieldErrors.isEmpty && prov.errorMessage != null) {
      _showError(prov.errorMessage!);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminItemProvider>();
    final existingPosterUrl = (_isEdit && _hasExistingPoster)
        ? ApiConfig.imageUrl(widget.item!.poster)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Kegiatan' : 'Tambah Kegiatan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Pratinjau & pilih poster
            GestureDetector(
              onTap: _pickPoster,
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                clipBehavior: Clip.antiAlias,
                child: _posterPath != null
                    ? Image.file(File(_posterPath!), fit: BoxFit.cover)
                    : existingPosterUrl != null
                        ? Image.network(
                            existingPosterUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _posterPrompt(),
                          )
                        : _posterPrompt(),
              ),
            ),
            if (_posterPath != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: prov.isSubmitting
                      ? null
                      : () => setState(() => _posterPath = null),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Batalkan Pilihan Poster'),
                ),
              ),
            ] else if (_hasExistingPoster) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed:
                      prov.isSubmitting ? null : _confirmDeletePoster,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: Color(0xFFDC2626),
                  ),
                  label: const Text(
                    'Hapus Poster',
                    style: TextStyle(color: Color(0xFFDC2626)),
                  ),
                ),
              ),
            ],
            if (prov.fieldError('poster') != null) ...[
              const SizedBox(height: 6),
              Text(
                prov.fieldError('poster')!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: prov.categories.any((c) => c.id == _categoryId)
                  ? _categoryId
                  : null,
              decoration: InputDecoration(
                labelText: 'Kategori *',
                errorText: prov.fieldError('category_id'),
              ),
              items: prov.categories
                  .map(
                    (c) => DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(c.name),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _categoryId = val),
              validator: (val) => val == null ? 'Kategori wajib dipilih' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Judul Kegiatan *',
                errorText: prov.fieldError('title'),
              ),
              validator: (val) =>
                  FormValidators.requiredField(val, 'Judul kegiatan'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _speakerController,
              decoration: InputDecoration(
                labelText: 'Pembicara / Narasumber (opsional)',
                errorText: prov.fieldError('speaker'),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: InputDecoration(
                labelText: 'Lokasi Pelaksanaan *',
                errorText: prov.fieldError('location'),
              ),
              validator: (val) => FormValidators.requiredField(val, 'Lokasi'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isDeadline: false),
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(
                      _eventDate == null
                          ? 'Tanggal Acara *'
                          : DateHelper.formatShortDate(
                              DateHelper.toApiDate(_eventDate!),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isDeadline: true),
                    icon: const Icon(Icons.event_busy, size: 18),
                    label: Text(
                      _deadlineDate == null
                          ? 'Batas Daftar *'
                          : DateHelper.formatShortDate(
                              DateHelper.toApiDate(_deadlineDate!),
                            ),
                    ),
                  ),
                ),
              ],
            ),
            if (prov.fieldError('registration_deadline') != null) ...[
              const SizedBox(height: 6),
              Text(
                prov.fieldError('registration_deadline')!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(isEnd: false),
                    icon: const Icon(Icons.access_time, size: 18),
                    label: Text(
                      _startTime == null
                          ? 'Jam Mulai *'
                          : _formatTimeOfDayColon(_startTime!),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(isEnd: true),
                    icon: const Icon(Icons.access_time_filled, size: 18),
                    label: Text(
                      _endTime == null
                          ? 'Jam Selesai'
                          : _formatTimeOfDayColon(_endTime!),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quotaController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Kuota *',
                      errorText: prov.fieldError('quota'),
                    ),
                    validator: (val) {
                      final n = int.tryParse(val?.trim() ?? '');
                      if (n == null || n < 1) {
                        return 'Kuota minimal 1';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      errorText: prov.fieldError('status'),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'draft', child: Text('Draf')),
                      DropdownMenuItem(value: 'open', child: Text('Dibuka')),
                      DropdownMenuItem(value: 'closed', child: Text('Ditutup')),
                      DropdownMenuItem(
                        value: 'finished',
                        child: Text('Selesai'),
                      ),
                      DropdownMenuItem(
                        value: 'cancelled',
                        child: Text('Dibatalkan'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _status = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Deskripsi Kegiatan (opsional)',
                errorText: prov.fieldError('description'),
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: prov.isSubmitting ? null : _submit,
              child: prov.isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Buat Kegiatan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterPrompt() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined,
            size: 36, color: Color(0xFF64748B)),
        SizedBox(height: 6),
        Text(
          'Ketuk untuk memilih poster (maks 2MB)',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
      ],
    );
  }
}
