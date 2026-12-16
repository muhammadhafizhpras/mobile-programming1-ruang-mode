import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/category.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/image_field.dart';
import '../../widgets/paged_view.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_badge.dart';

/// Manajemen kategori (CRUD + pencarian).
class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  String _search = '';
  int _version = 0;

  Future<void> _open([Category? category]) async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => CategoryFormScreen(category: category)));
    if (saved == true) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.read<AdminService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SearchField(hint: 'Cari kategori', onChanged: (v) => setState(() => _search = v)),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: const Text('Kategori'),
      ),
      body: PagedView<Category>(
        key: ValueKey('$_search|$_version'),
        padding: const EdgeInsets.only(bottom: 96),
        fetch: (page) => admin.categories(page: page, search: _search),
        countLabel: (total) => '$total kategori',
        empty: const EmptyState(icon: Icons.category_outlined, title: 'Belum ada kategori'),
        itemBuilder: (context, c, _) => ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          leading: SizedBox(width: 56, height: 44, child: AppImage(c.image, radius: 2, icon: Icons.category_outlined)),
          title: Text(
            c.name,
            style: TextStyle(fontWeight: FontWeight.w700, color: c.isActive ? AppColors.text : AppColors.faint),
          ),
          subtitle: Text(
            c.description?.isNotEmpty == true ? c.description! : 'Tanpa deskripsi',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${c.productsCount ?? 0} produk',
                style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: tabular),
              ),
              if (!c.isActive) ...[
                const SizedBox(height: 4),
                const StatusBadge(label: 'Nonaktif', color: AppColors.muted),
              ],
            ],
          ),
          onTap: () => _open(c),
        ),
      ),
    );
  }
}

class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({super.key, this.category});

  final Category? category;

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _c = widget.category;
  late final _name = TextEditingController(text: _c?.name ?? '');
  late final _description = TextEditingController(text: _c?.description ?? '');
  late bool _active = _c?.isActive ?? true;
  ImageValue? _image;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final msg = await context.read<AdminService>().saveCategory(
        id: _c?.id,
        fields: {
          'name': _name.text.trim(),
          'description': _description.text.trim(),
          'is_active': _active ? '1' : '0',
          if (_image?.url != null) 'image_url': _image!.url!,
        },
        image: _image?.file,
      );
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete() async {
    final count = _c!.productsCount ?? 0;
    final ok = await confirmDialog(
      context,
      title: 'Hapus kategori?',
      message: count > 0
          ? 'Kategori "${_c.name}" berisi $count produk. Semua produk di dalamnya ikut terhapus. '
                'Nonaktifkan saja bila hanya ingin menyembunyikannya.'
          : 'Kategori "${_c.name}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<AdminService>().deleteCategory(_c.id);
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_c == null ? 'Tambah kategori' : 'Edit kategori'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            FormSection(
              'Gambar',
              child: ImageField(currentUrl: _c?.image, aspectRatio: 4 / 3, onChanged: (v) => _image = v),
            ),
            FormSection(
              'Informasi kategori',
              child: Column(
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nama kategori *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            SwitchListTile(
              title: const Text('Aktif'),
              subtitle: const Text('Kategori & produknya tampil di toko'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const Divider(),
            if (_c != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 48, 16, 0),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
                  ),
                  onPressed: _loading ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus kategori'),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: LoadingButton(label: 'Simpan kategori', loading: _loading, onPressed: _save),
      ),
    );
  }
}
