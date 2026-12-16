import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../services/store_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import '../auth/login_screen.dart';
import 'catalog_screen.dart';
import 'customer_shell.dart';
import 'product_detail_screen.dart';

/// Beranda toko: produk pembuka, kategori, unggulan, produk terbaru.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<HomeData> _future = context.read<StoreService>().home();

  Future<void> _reload() async {
    final future = context.read<StoreService>().home();
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Wordmark(size: 22),
        actions: [
          IconButton(
            tooltip: 'Cari produk',
            icon: const Icon(Icons.search),
            onPressed: () => customerTab.value = CustomerTabs.catalog,
          ),
          if (!auth.isLoggedIn)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(onPressed: () => openLogin(context), child: const Text('Masuk')),
            ),
        ],
      ),
      body: AsyncView<HomeData>(
        future: _future,
        onRetry: _reload,
        builder: (context, data) {
          final lead = data.featured.isNotEmpty ? data.featured.first : (data.latest.isEmpty ? null : data.latest.first);
          final featured = data.featured.where((p) => p.id != lead?.id).toList();
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (lead != null) _LeadProduct(product: lead, greeting: auth.user?.name),
                if (!auth.isLoggedIn) const _GuestNote(),
                if (data.categories.isNotEmpty) ...[
                  SectionHeader('Kategori', trailing: '${data.categories.length}'),
                  _CategoryRow(categories: data.categories),
                ],
                if (featured.isNotEmpty) ...[
                  const SectionHeader('Unggulan minggu ini'),
                  _ProductStrip(products: featured),
                ],
                SectionHeader(
                  'Baru masuk',
                  action: 'Lihat semua',
                  onAction: () => customerTab.value = CustomerTabs.catalog,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: productGridDelegateOf(context),
                    itemCount: data.latest.length,
                    itemBuilder: (context, i) =>
                        ProductCard(product: data.latest[i], onTap: () => openProduct(context, data.latest[i])),
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined, size: 20, color: AppColors.muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Ongkir flat ${rupiah(data.shippingCost)} ke seluruh Indonesia · ${data.productCount} produk tersedia',
                          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

void openProduct(BuildContext context, Product product) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product.id, initial: product)),
  );
}

/// Produk pembuka selebar layar (foto 4:5) dengan nama & harga di bawahnya.
class _LeadProduct extends StatelessWidget {
  const _LeadProduct({required this.product, this.greeting});

  final Product product;
  final String? greeting;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    // Di layar lebar foto dibatasi agar tidak memenuhi seluruh tinggi layar
    final imageHeight = (width * 1.25).clamp(0.0, MediaQuery.sizeOf(context).height * 0.62);

    return InkWell(
      onTap: () => openProduct(context, product),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: imageHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(product.image),
                if (product.isOnSale)
                  Positioned(left: 16, top: 16, child: Tag('-${product.discountPercent}%', color: AppColors.notaRed)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting == null ? 'Pilihan minggu ini' : 'Halo $greeting, ini pilihan minggu ini',
                        style: const TextStyle(color: AppColors.muted, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(product.name, style: text.headlineSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      PriceText(
                        price: product.effectivePrice,
                        originalPrice: product.isOnSale ? product.price : null,
                        size: 16,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, color: AppColors.ink),
                const SizedBox(width: 8),
              ],
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}

class _GuestNote extends StatelessWidget {
  const _GuestNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.ground,
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Lihat-lihat dan isi keranjang tanpa akun. Akun baru diminta saat checkout.',
              style: TextStyle(fontSize: 13.5, color: AppColors.muted),
            ),
          ),
          TextButton(onPressed: () => openLogin(context), child: const Text('Masuk')),
        ],
      ),
    );
  }
}

/// Kategori sebagai tombol teks dengan jumlah produk.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final c = categories[i];
          return SizedBox(
            width: 104,
            child: InkWell(
              borderRadius: BorderRadius.circular(2),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CatalogScreen(initialCategory: c, standalone: true)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 78, width: 104, child: AppImage(c.image, radius: 2, icon: Icons.category_outlined)),
                  const SizedBox(height: 8),
                  Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                  if (c.productsCount != null)
                    Text('${c.productsCount} produk', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProductStrip extends StatelessWidget {
  const _ProductStrip({required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    const tileW = 156.0;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return SizedBox(
      height: tileW * 1.25 + 86 * scale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(
          width: tileW,
          child: ProductCard(product: products[i], onTap: () => openProduct(context, products[i])),
        ),
      ),
    );
  }
}
