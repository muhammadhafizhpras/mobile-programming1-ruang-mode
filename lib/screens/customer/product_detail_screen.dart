import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../services/store_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import 'customer_shell.dart';

/// Detail produk: foto, harga, stok, varian ukuran/warna, jumlah & produk terkait.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId, this.initial});

  final int productId;
  final Product? initial;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<ProductDetail> _future = _load();
  String? _size;
  String? _color;
  int _qty = 1;
  bool _showVariantError = false;

  Future<ProductDetail> _load() async {
    final detail = await context.read<StoreService>().product(widget.productId);
    // Bila hanya ada satu pilihan, langsung pilih otomatis
    if (detail.product.sizes.length == 1) _size = detail.product.sizes.first;
    if (detail.product.colors.length == 1) _color = detail.product.colors.first;
    return detail;
  }

  void _addToCart(Product product) {
    final missingSize = product.sizes.isNotEmpty && _size == null;
    final missingColor = product.colors.isNotEmpty && _color == null;
    if (missingSize || missingColor) {
      setState(() => _showVariantError = true);
      showSnack(context, missingSize ? 'Pilih ukuran terlebih dahulu' : 'Pilih warna terlebih dahulu', error: true);
      return;
    }

    final cart = context.read<CartProvider>();
    final added = cart.add(product, quantity: _qty, size: _size ?? '', color: _color ?? '');
    if (!added) {
      showSnack(
        context,
        'Stok tidak cukup. Sisa ${product.stock}, sudah di keranjang ${cart.quantityOf(product.id)}.',
        error: true,
      );
      return;
    }

    final variant = [_size, _color].whereType<String>().join(' · ');
    setState(() => _qty = 1);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${product.name}${variant.isEmpty ? '' : ' ($variant)'} masuk keranjang'),
          action: SnackBarAction(label: 'Lihat', onPressed: () => goToTab(context, CustomerTabs.cart)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProductDetail>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError && widget.initial == null) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(message: snapshot.error.toString(), onRetry: () => setState(() => _future = _load())),
          );
        }
        final product = snapshot.data?.product ?? widget.initial;
        if (product == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          );
        }
        final loaded = snapshot.hasData;
        final size = MediaQuery.sizeOf(context);
        final imageHeight = (size.width * 1.25).clamp(0.0, size.height * 0.68);

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: imageHeight,
                backgroundColor: AppColors.paper,
                leading: Padding(
                  padding: const EdgeInsets.all(4),
                  child: IconButton.filled(
                    tooltip: 'Kembali',
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.text),
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(background: AppImage(product.image)),
                actions: const [_CartAction()],
              ),
              SliverToBoxAdapter(child: _info(product, loaded, snapshot.hasError)),
              if (snapshot.data?.related.isNotEmpty ?? false) ...[
                const SliverToBoxAdapter(child: SectionHeader('Dari kategori yang sama')),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate: productGridDelegateOf(context),
                    itemCount: snapshot.data!.related.length,
                    itemBuilder: (context, i) {
                      final p = snapshot.data!.related[i];
                      return ProductCard(
                        product: p,
                        onTap: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id, initial: p)),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
          bottomNavigationBar: _bottomBar(product, loaded),
        );
      },
    );
  }

  Widget _info(Product product, bool loaded, bool failed) {
    final text = Theme.of(context).textTheme;
    final cart = context.watch<CartProvider>();
    final inCart = cart.quantityOf(product.id);
    final remaining = cart.remainingFor(product);
    if (_qty > remaining && remaining > 0) _qty = remaining;

    final stockText = product.isOutOfStock
        ? 'Stok habis'
        : product.stock <= 5
        ? 'Sisa ${product.stock} — segera habis'
        : 'Stok ${product.stock}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(product.name, style: text.headlineSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              PriceText(price: product.effectivePrice, originalPrice: product.isOnSale ? product.price : null, size: 22),
              if (product.isOnSale) ...[
                const SizedBox(width: 10),
                Tag('-${product.discountPercent}%', color: AppColors.notaRed),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            stockText,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: product.isOutOfStock
                  ? AppColors.danger
                  : (product.stock <= 5 ? AppColors.warning : AppColors.success),
            ),
          ),
          if (failed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Data terbaru belum bisa dimuat. Periksa koneksi.',
                style: TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ),
          if (product.sizes.isNotEmpty) ...[
            const SizedBox(height: 22),
            _variantLabel('Ukuran', _size, product.sizes.length > 1),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in product.sizes)
                  ChoiceChip(label: Text(s), selected: _size == s, onSelected: (_) => setState(() => _size = s)),
              ],
            ),
          ],
          if (product.colors.isNotEmpty) ...[
            const SizedBox(height: 18),
            _variantLabel('Warna', _color, product.colors.length > 1),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in product.colors)
                  ChoiceChip(label: Text(c), selected: _color == c, onSelected: (_) => setState(() => _color = c)),
              ],
            ),
          ],
          if (!product.isOutOfStock) ...[
            const SizedBox(height: 18),
            Text('JUMLAH', style: formLabel(color: AppColors.text)),
            const SizedBox(height: 8),
            Row(
              children: [
                QuantityStepper(
                  value: remaining == 0 ? 0 : _qty,
                  min: remaining == 0 ? 0 : 1,
                  max: remaining,
                  onChanged: (v) => setState(() => _qty = v),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    inCart > 0 ? '$inCart sudah di keranjang' : '$remaining tersedia',
                    style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          InfoRow('SKU', product.sku),
          if (product.category != null) InfoRow('Kategori', product.category!.name),
          if (product.material?.isNotEmpty ?? false) InfoRow('Bahan', product.material!),
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 14),
          Text('DESKRIPSI', style: formLabel(color: AppColors.text)),
          const SizedBox(height: 6),
          Text(
            (product.description?.isNotEmpty ?? false)
                ? product.description!
                : '${product.name} berbahan ${product.material ?? 'pilihan'}, nyaman dipakai sehari-hari.',
            style: const TextStyle(color: AppColors.muted, height: 1.55),
          ),
          if (!loaded && !failed)
            const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)),
        ],
      ),
    );
  }

  Widget _variantLabel(String label, String? value, bool required) {
    final missing = _showVariantError && required && value == null;
    return Text.rich(
      TextSpan(
        text: label.toUpperCase(),
        style: formLabel(color: missing ? AppColors.danger : AppColors.text),
        children: [
          TextSpan(
            text: value != null ? '   $value' : (missing ? '   belum dipilih' : ''),
            style: TextStyle(
              fontFamily: 'Archivo',
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
              color: missing ? AppColors.danger : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(Product product, bool loaded) {
    final remaining = context.watch<CartProvider>().remainingFor(product);
    final String label;
    if (product.isOutOfStock) {
      label = 'Stok habis';
    } else if (remaining == 0) {
      label = 'Semua stok sudah di keranjang';
    } else {
      label = 'Tambah ke keranjang';
    }
    return BottomActionBar(
      child: FilledButton.icon(
        onPressed: !loaded || remaining == 0 ? null : () => _addToCart(product),
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: Text(label),
      ),
    );
  }
}

class _CartAction extends StatelessWidget {
  const _CartAction();

  @override
  Widget build(BuildContext context) {
    final qty = context.select<CartProvider, int>((c) => c.totalQuantity);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: IconButton.filled(
        tooltip: 'Keranjang',
        style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.text),
        onPressed: () => goToTab(context, CustomerTabs.cart),
        icon: Badge(isLabelVisible: qty > 0, label: Text('$qty'), child: const Icon(Icons.shopping_bag_outlined)),
      ),
    );
  }
}
