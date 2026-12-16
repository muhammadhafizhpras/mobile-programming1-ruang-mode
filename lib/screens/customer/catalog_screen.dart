import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/store_service.dart';
import '../../widgets/common.dart';
import '../../widgets/paged_view.dart';
import '../../widgets/product_card.dart';
import '../../widgets/search_field.dart';
import 'home_screen.dart';

/// Katalog produk: pencarian nama, filter kategori, 12 produk per halaman.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.initialCategory, this.standalone = false});

  final Category? initialCategory;

  /// true bila dibuka sebagai halaman terpisah (mis. dari kategori di beranda).
  final bool standalone;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late int? _categoryId = widget.initialCategory?.id;
  String _search = '';
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  void _loadCategories() {
    context
        .read<StoreService>()
        .categories()
        .then((c) {
          if (mounted) setState(() => _categories = c);
        })
        .catchError((_) {});
  }

  String get _title {
    if (!widget.standalone) return 'Katalog';
    return _categories.where((c) => c.id == _categoryId).firstOrNull?.name ??
        widget.initialCategory?.name ??
        'Katalog';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<StoreService>();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.standalone,
        title: Text(_title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(116),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: SearchField(hint: 'Cari nama produk', onChanged: (v) => setState(() => _search = v)),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _chip('Semua', null),
                    for (final c in _categories) _chip(c.name, c.id),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
      body: PagedView<Product>(
        key: ValueKey('$_search|$_categoryId'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        fetch: (page) => store.products(page: page, search: _search, categoryId: _categoryId),
        gridDelegate: productGridDelegateOf(context),
        countLabel: (total) => '$total produk',
        empty: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Produk tidak ditemukan',
          message: _search.isEmpty
              ? 'Belum ada produk di kategori ini.'
              : 'Tidak ada produk dengan nama "$_search". Coba kata kunci lain.',
        ),
        itemBuilder: (context, product, _) => ProductCard(product: product, onTap: () => openProduct(context, product)),
      ),
    );
  }

  Widget _chip(String label, int? id) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _categoryId == id,
        onSelected: (_) => setState(() => _categoryId = id),
      ),
    );
  }
}
