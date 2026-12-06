import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/date_helper.dart';
import '../../providers/item_provider.dart';
import '../../widgets/event_card.dart';
import '../../widgets/state_views.dart';
import 'event_detail_screen.dart';

/// Halaman Daftar Kegiatan untuk User dengan pencarian, filter, dan paginasi.
class UserEventsScreen extends StatefulWidget {
  const UserEventsScreen({super.key});

  @override
  State<UserEventsScreen> createState() => _UserEventsScreenState();
}

class _UserEventsScreenState extends State<UserEventsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<ItemProvider>();
      _searchController.text = prov.search;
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

  Future<void> _pickEventDate(ItemProvider prov) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateHelper.parseDateOnly(prov.eventDate) ?? now,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      await prov.applyFilters(eventDate: DateHelper.toApiDate(picked));
    }
  }

  void _openFilterSheet(ItemProvider prov) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Filter Kegiatan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int?>(
                initialValue: prov.categories.any((c) => c.id == prov.categoryId)
                    ? prov.categoryId
                    : null,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Semua Kategori'),
                  ),
                  ...prov.categories.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.name),
                    ),
                  ),
                ],
                onChanged: (val) {
                  Navigator.pop(ctx);
                  prov.applyFilters(
                    categoryId: val,
                    clearCategory: val == null,
                  );
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: prov.status,
                decoration: const InputDecoration(labelText: 'Status Kegiatan'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Semua Status')),
                  DropdownMenuItem(value: 'open', child: Text('Dibuka')),
                  DropdownMenuItem(value: 'closed', child: Text('Ditutup')),
                  DropdownMenuItem(value: 'finished', child: Text('Selesai')),
                  DropdownMenuItem(value: 'cancelled', child: Text('Dibatalkan')),
                ],
                onChanged: (val) {
                  Navigator.pop(ctx);
                  prov.applyFilters(status: val, clearStatus: val == null);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickEventDate(prov);
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        prov.eventDate != null
                            ? DateHelper.formatShortDate(prov.eventDate)
                            : 'Pilih Tanggal',
                      ),
                    ),
                  ),
                  if (prov.hasActiveFilters) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _searchController.clear();
                          prov.resetFilters();
                        },
                        child: const Text('Reset Filter'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ItemProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (val) => prov.applyFilters(search: val),
                  decoration: InputDecoration(
                    hintText: 'Cari judul, pembicara, lokasi...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              prov.applyFilters(search: '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => _openFilterSheet(prov),
                icon: Badge(
                  isLabelVisible: prov.hasActiveFilters,
                  child: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
        ),
        if (prov.hasActiveFilters)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Filter aktif',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    prov.resetFilters();
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
        Expanded(
          child: _buildBody(prov),
        ),
      ],
    );
  }

  Widget _buildBody(ItemProvider prov) {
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
            EmptyView(
              title: 'Tidak ada kegiatan ditemukan',
              subtitle: 'Coba ubah kata kunci pencarian atau filter.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: prov.loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: prov.items.length + (prov.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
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
          return EventCard(
            item: item,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EventDetailScreen(itemId: item.id),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
