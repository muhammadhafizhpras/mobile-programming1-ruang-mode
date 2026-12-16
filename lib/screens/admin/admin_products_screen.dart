import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/image_field.dart';
import '../../widgets/order_view.dart';
import '../../widgets/paged_view.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_badge.dart';
import 'admin_orders_screen.dart';

/// Manajemen produk: cari nama/SKU, filter kategori & status aktif.
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  String _search = '';
  int? _category;
  String? _status;
  int _version = 0;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  void _loadCategories() {
    context
        .read<AdminService>()
        .allCategories()
        .then((c) {
          if (mounted) setState(() => _categories = c);
        })
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.read<AdminService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Produk'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(116),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: SearchField(hint: 'Cari nama atau SKU', onChanged: (v) => setState(() => _search = v)),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final s in const [(null, 'Semua'), ('active', 'Aktif'), ('inactive', 'Nonaktif')])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(s.$2),
                          selected: _status == s.$1,
                          onSelected: (_) => setState(() => _status = s.$1),
                        ),
                      ),
                    const VerticalDivider(width: 16, indent: 10, endIndent: 10),
                    for (final c in _categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c.name),
                          selected: _category == c.id,
                          onSelected: (sel) => setState(() => _category = _category == c.id ? null : c.id),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final saved = await Navigator.of(
            context,
          ).push<bool>(MaterialPageRoute(builder: (_) => const ProductFormScreen()));
          if (saved == true) setState(() => _version++);
        },
        icon: const Icon(Icons.add),
        label: const Text('Produk'),
      ),
      body: PagedView<Product>(
        key: ValueKey('$_search|$_category|$_status|$_version'),
        padding: const EdgeInsets.only(bottom: 96),
        fetch: (page) => admin.products(page: page, search: _search, categoryId: _category, status: _status),
        countLabel: (total) => '$total produk',
        empty: const EmptyState(icon: Icons.checkroom_outlined, title: 'Produk tidak ditemukan'),
        itemBuilder: (context, p, reload) => ProductRow(
          product: p,
          onTap: () async {
            await Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => AdminProductDetailScreen(productId: p.id)));
            reload();
          },
        ),
      ),
    );
  }
}

/// Baris produk untuk admin: foto, nama, SKU · kategori, harga & stok rata kanan.
class ProductRow extends StatelessWidget {
  const ProductRow({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final stockColor = p.stock <= 5 ? AppColors.danger : (p.isLowStock ? AppColors.warning : AppColors.muted);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            SizedBox(width: 56, height: 70, child: AppImage(p.image, radius: 2)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.isActive ? AppColors.text : AppColors.faint),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${p.sku} · ${p.category?.name ?? '-'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  if (!p.isActive || p.isFeatured) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        if (!p.isActive) const StatusBadge(label: 'Nonaktif', color: AppColors.muted),
                        if (p.isFeatured) const StatusBadge(label: 'Unggulan', color: AppColors.ink),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rupiah(p.effectivePrice),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: tabular,
                    color: p.isOnSale ? AppColors.notaRed : AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'stok ${p.stock}',
                  style: TextStyle(fontSize: 13, color: stockColor, fontWeight: FontWeight.w600, fontFeatures: tabular),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Detail produk (admin) + daftar item pesanan yang memuat produk ini.
class AdminProductDetailScreen extends StatefulWidget {
  const AdminProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  State<AdminProductDetailScreen> createState() => _AdminProductDetailScreenState();
}

class _AdminProductDetailScreenState extends State<AdminProductDetailScreen> {
  late Future<(Product, List<ProductOrderLine>)> _future = context.read<AdminService>().product(widget.productId);

  void _reload() => setState(() => _future = context.read<AdminService>().product(widget.productId));

  Future<void> _delete(Product p, int orderCount) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus produk?',
      message: orderCount > 0
          ? '"${p.name}" pernah dipesan $orderCount kali. Menghapusnya juga menghapus baris barang di pesanan tersebut. '
                'Sebaiknya nonaktifkan produk saja bila hanya ingin menyembunyikannya.'
          : '"${p.name}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<AdminService>().deleteProduct(p.id);
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Product, List<ProductOrderLine>)>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail produk')),
            body: snap.hasError
                ? ErrorView(message: snap.error.toString(), onRetry: _reload)
                : const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          );
        }
        final (p, lines) = snap.data!;
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail produk'),
            actions: [
              IconButton(
                tooltip: 'Edit produk',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final saved = await Navigator.of(
                    context,
                  ).push<bool>(MaterialPageRoute(builder: (_) => ProductFormScreen(product: p)));
                  if (saved == true) _reload();
                },
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 112, height: 140, child: AppImage(p.image, radius: 2)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: text.titleLarge),
                            const SizedBox(height: 4),
                            Text(p.category?.name ?? '-', style: const TextStyle(color: AppColors.muted)),
                            const SizedBox(height: 10),
                            PriceText(price: p.effectivePrice, originalPrice: p.isOnSale ? p.price : null, size: 18),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                StatusBadge(
                                  label: p.isActive ? 'Aktif' : 'Nonaktif',
                                  color: p.isActive ? AppColors.success : AppColors.muted,
                                ),
                                if (p.isFeatured) const StatusBadge(label: 'Unggulan', color: AppColors.ink),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionGap(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    children: [
                      InfoRow('SKU', p.sku),
                      InfoRow(
                        'Stok',
                        '${p.stock}',
                        valueColor: p.stock <= 5 ? AppColors.danger : (p.isLowStock ? AppColors.warning : null),
                      ),
                      InfoRow('Harga normal', rupiah(p.price)),
                      InfoRow('Harga diskon', p.salePrice == null ? '-' : rupiah(p.salePrice!)),
                      InfoRow('Ukuran', p.size?.isNotEmpty == true ? p.size! : '-'),
                      InfoRow('Warna', p.color?.isNotEmpty == true ? p.color! : '-'),
                      InfoRow('Bahan', p.material?.isNotEmpty == true ? p.material! : '-'),
                    ],
                  ),
                ),
                if (p.description?.isNotEmpty == true) ...[
                  const Divider(indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(p.description!, style: const TextStyle(color: AppColors.muted, height: 1.5)),
                  ),
                ],
                const SectionGap(),
                SectionHeader('Riwayat pesanan', trailing: '${lines.length}', padding: const EdgeInsets.fromLTRB(16, 16, 16, 8)),
                if (lines.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text('Produk ini belum pernah dipesan.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final l in lines) ...[
                  const Divider(indent: 16),
                  ListTile(
                    title: Text(
                      l.orderNumber,
                      style: const TextStyle(fontFamily: condensedFont, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                    ),
                    subtitle: Text('${l.quantity} pcs${l.variant.isEmpty ? '' : ' · ${l.variant}'}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(rupiah(l.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
                        const SizedBox(height: 4),
                        StatusBadge.order(l.status, l.statusLabel),
                      ],
                    ),
                    onTap: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => AdminOrderDetailScreen(orderId: l.orderId))),
                  ),
                ],
                const SizedBox(height: 40),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
                    ),
                    onPressed: () => _delete(p, lines.length),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus produk'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Form tambah / edit produk (validasi sama dengan ProductController web).
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Product? _p = widget.product;
  late final _name = TextEditingController(text: _p?.name ?? '');
  late final _sku = TextEditingController(text: _p?.sku ?? '');
  late final _price = TextEditingController(text: _p == null ? '' : _p.price.toStringAsFixed(0));
  late final _salePrice = TextEditingController(text: _p?.salePrice?.toStringAsFixed(0) ?? '');
  late final _stock = TextEditingController(text: _p == null ? '' : '${_p.stock}');
  late final _size = TextEditingController(text: _p?.size ?? '');
  late final _color = TextEditingController(text: _p?.color ?? '');
  late final _material = TextEditingController(text: _p?.material ?? '');
  late final _description = TextEditingController(text: _p?.description ?? '');
  late int? _categoryId = _p?.categoryId;
  late bool _active = _p?.isActive ?? true;
  late bool _featured = _p?.isFeatured ?? false;
  ImageValue? _image;
  bool _loading = false;
  ApiException? _error;
  late Future<List<Category>> _categories = context.read<AdminService>().allCategories();

  @override
  void dispose() {
    for (final c in [_name, _sku, _price, _salePrice, _stock, _size, _color, _material, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _server(String field) => _error?.fieldError(field);

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) {
      showSnack(context, 'Periksa kembali isian yang ditandai merah', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final msg = await context.read<AdminService>().saveProduct(
        id: _p?.id,
        fields: {
          'name': _name.text.trim(),
          'category_id': '$_categoryId',
          'sku': _sku.text.trim().toUpperCase(),
          'price': _price.text.trim(),
          'sale_price': _salePrice.text.trim(),
          'stock': _stock.text.trim(),
          'size': _size.text.trim(),
          'color': _color.text.trim(),
          'material': _material.text.trim(),
          'description': _description.text.trim(),
          'is_active': _active ? '1' : '0',
          'is_featured': _featured ? '1' : '0',
          if (_image?.url != null) 'image_url': _image!.url!,
        },
        image: _image?.file,
      );
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      _formKey.currentState!.validate();
      if (e.errors.isEmpty || e.errors.containsKey('image') || e.errors.containsKey('image_url')) {
        showSnack(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)];
    const gap = SizedBox(height: 14);

    return Scaffold(
      appBar: AppBar(title: Text(_p == null ? 'Tambah produk' : 'Edit produk')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            FormSection('Foto', child: ImageField(currentUrl: _p?.image, onChanged: (v) => _image = v)),
            FormSection(
              'Informasi produk',
              child: Column(
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nama produk *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : _server('name'),
                  ),
                  gap,
                  FutureBuilder<List<Category>>(
                    future: _categories,
                    builder: (context, snap) => DropdownButtonFormField<int>(
                      key: ValueKey(snap.hasData),
                      initialValue: snap.hasData && snap.data!.any((c) => c.id == _categoryId) ? _categoryId : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Kategori *',
                        helperText: snap.hasError ? 'Gagal memuat kategori' : null,
                        suffixIcon: snap.hasError
                            ? IconButton(
                                tooltip: 'Muat ulang kategori',
                                onPressed: () => setState(
                                  () => _categories = context.read<AdminService>().allCategories(),
                                ),
                                icon: const Icon(Icons.refresh),
                              )
                            : null,
                      ),
                      items: [
                        for (final c in snap.data ?? <Category>[]) DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => _categoryId = v,
                      validator: (v) => v == null ? 'Pilih kategori' : _server('category_id'),
                    ),
                  ),
                  gap,
                  TextFormField(
                    controller: _sku,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'SKU *', hintText: 'mis. BW-005'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'SKU wajib diisi' : _server('sku'),
                  ),
                  gap,
                  TextFormField(
                    controller: _description,
                    maxLines: 4,
                    minLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                  ),
                ],
              ),
            ),
            FormSection(
              'Harga & stok',
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          inputFormatters: digits,
                          decoration: const InputDecoration(labelText: 'Harga *', prefixText: 'Rp '),
                          validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : _server('price'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _salePrice,
                          keyboardType: TextInputType.number,
                          inputFormatters: digits,
                          decoration: const InputDecoration(labelText: 'Harga diskon', prefixText: 'Rp '),
                          validator: (v) {
                            if (v != null && v.isNotEmpty) {
                              final sale = double.parse(v);
                              final price = double.tryParse(_price.text) ?? 0;
                              if (sale >= price) return 'Harus di bawah harga normal';
                            }
                            return _server('sale_price');
                          },
                        ),
                      ),
                    ],
                  ),
                  gap,
                  TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    decoration: const InputDecoration(labelText: 'Stok *', suffixText: 'pcs'),
                    validator: (v) => (v == null || v.isEmpty) ? 'Stok wajib diisi' : _server('stock'),
                  ),
                ],
              ),
            ),
            FormSection(
              'Varian',
              child: Column(
                children: [
                  TextFormField(
                    controller: _size,
                    decoration: const InputDecoration(
                      labelText: 'Ukuran',
                      hintText: 'S/M/L/XL',
                      helperText: 'Pisahkan pilihan dengan / atau koma',
                    ),
                  ),
                  gap,
                  TextFormField(
                    controller: _color,
                    decoration: const InputDecoration(labelText: 'Warna', hintText: 'Hitam, Putih, Navy'),
                  ),
                  gap,
                  TextFormField(
                    controller: _material,
                    decoration: const InputDecoration(labelText: 'Bahan', hintText: 'Katun'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            SwitchListTile(
              title: const Text('Aktif'),
              subtitle: const Text('Tampil dan bisa dibeli di toko'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const Divider(indent: 16),
            SwitchListTile(
              title: const Text('Produk unggulan'),
              subtitle: const Text('Tampil di bagian unggulan beranda'),
              value: _featured,
              onChanged: (v) => setState(() => _featured = v),
            ),
            const Divider(),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: LoadingButton(label: 'Simpan produk', loading: _loading, onPressed: _save),
      ),
    );
  }
}
