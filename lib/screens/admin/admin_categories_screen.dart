import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/form_validators.dart';
import '../../models/category.dart';
import '../../providers/admin_category_provider.dart';
import '../../widgets/state_views.dart';

/// Halaman Kelola Kategori (CRUD) untuk Admin.
class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminCategoryProvider>().loadCategories();
    });
  }

  Future<void> _openFormDialog({Category? category}) async {
    final messenger = ScaffoldMessenger.of(context);
    final prov = context.read<AdminCategoryProvider>();
    prov.clearErrors();

    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: category?.name ?? '');
    final descController =
        TextEditingController(text: category?.description ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => Consumer<AdminCategoryProvider>(
        builder: (ctx, state, _) => AlertDialog(
          title: Text(category == null ? 'Tambah Kategori' : 'Ubah Kategori'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nama Kategori *',
                    errorText: state.fieldError('name'),
                  ),
                  validator: (val) =>
                      FormValidators.requiredField(val, 'Nama kategori'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                    errorText: state.fieldError('description'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  state.isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: state.isSubmitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      final ok = category == null
                          ? await prov.createCategory(
                              name: nameController.text,
                              description: descController.text,
                            )
                          : await prov.updateCategory(
                              id: category.id,
                              name: nameController.text,
                              description: descController.text,
                            );
                      if (ok && ctx.mounted) {
                        Navigator.of(ctx).pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              category == null
                                  ? 'Kategori berhasil ditambahkan'
                                  : 'Kategori berhasil diperbarui',
                            ),
                            backgroundColor: const Color(0xFF15803D),
                          ),
                        );
                      }
                    },
              child: Text(state.isSubmitting ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Yakin ingin menghapus kategori "${category.name}"?'),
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

    final prov = context.read<AdminCategoryProvider>();
    final msg = await prov.deleteCategory(category.id);
    if (!mounted) return;

    if (msg != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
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
    final prov = context.watch<AdminCategoryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kategori')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openFormDialog(),
        child: const Icon(Icons.add),
      ),
      body: prov.isLoading && prov.categories.isEmpty
          ? const LoadingView()
          : prov.errorMessage != null && prov.categories.isEmpty
              ? ErrorView(
                  message: prov.errorMessage!,
                  onRetry: prov.loadCategories,
                )
              : prov.categories.isEmpty
                  ? RefreshIndicator(
                      onRefresh: prov.loadCategories,
                      child: ListView(
                        children: const [
                          SizedBox(height: 120),
                          EmptyView(title: 'Belum ada kategori'),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: prov.loadCategories,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: prov.categories.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final cat = prov.categories[index];
                          return Card(
                            child: ListTile(
                              title: Text(
                                cat.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${cat.description ?? 'Tanpa deskripsi'}\nJumlah kegiatan: ${cat.itemsCount ?? 0}',
                              ),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _openFormDialog(category: cat);
                                  } else if (action == 'delete') {
                                    _confirmDelete(cat);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Ubah'),
                                  ),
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
                    ),
    );
  }
}
