import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/cart_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/store_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import 'checkout_screen.dart';
import 'customer_shell.dart';
import 'product_detail_screen.dart';

/// Keranjang belanja: atur jumlah, hapus item, ringkasan & checkout.
/// Isi keranjang dicocokkan dengan harga/stok terbaru setiap kali tab dibuka.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<String> _changes = const [];
  String? _syncError;

  @override
  void initState() {
    super.initState();
    customerTab.addListener(_onTab);
  }

  @override
  void dispose() {
    customerTab.removeListener(_onTab);
    super.dispose();
  }

  void _onTab() {
    if (customerTab.value == CustomerTabs.cart) _sync();
  }

  Future<void> _sync() async {
    final cart = context.read<CartProvider>();
    final store = context.read<StoreService>();
    try {
      final result = await cart.sync(store.productOnly);
      if (mounted) {
        setState(() {
          _changes = result.changes;
          _syncError = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _syncError = e.message);
    }
  }

  Future<void> _checkout() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      final ok = await openLogin(context, reason: 'Masuk atau daftar dulu untuk menyelesaikan pesanan.');
      if (!ok || !mounted || context.read<AuthProvider>().isAdmin) return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckoutScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    Widget body;
    if (cart.isEmpty) {
      body = EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Keranjang masih kosong',
        message: _changes.isNotEmpty ? _changes.join('\n') : 'Pilih produk di katalog, lalu tekan "Tambah ke keranjang".',
        action: 'Buka katalog',
        onAction: () => customerTab.value = CustomerTabs.catalog,
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _sync,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            if (_changes.isNotEmpty || _syncError != null)
              _Notice(
                lines: _syncError != null ? ['Harga & stok belum bisa dicek: $_syncError'] : _changes,
                error: _syncError != null,
                onClose: () => setState(() {
                  _changes = const [];
                  _syncError = null;
                }),
              ),
            for (final item in cart.items) ...[_CartRow(item: item), const Divider(indent: 16)],
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(cart.isEmpty ? 'Keranjang' : 'Keranjang (${cart.totalQuantity})'),
        bottom: cart.syncing
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: body,
      bottomNavigationBar: cart.isEmpty ? null : _Summary(cart: cart, onCheckout: _checkout),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.lines, required this.onClose, this.error = false});

  final List<String> lines;
  final VoidCallback onClose;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: error ? const Color(0xFFFCEDEA) : AppColors.copyYellow,
      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(error ? Icons.error_outline : Icons.info_outline, size: 20, color: AppColors.text),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(lines.join('\n'), style: const TextStyle(fontSize: 13.5)),
            ),
          ),
          IconButton(tooltip: 'Tutup', onPressed: onClose, icon: const Icon(Icons.close, size: 20)),
        ],
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.item});

  final CartItem item;

  void _remove(BuildContext context) {
    final cart = context.read<CartProvider>();
    cart.remove(item.key);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} dihapus dari keranjang'),
          action: SnackBarAction(label: 'Urungkan', onPressed: () => cart.restore(item)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    return Dismissible(
      key: ValueKey(item.key),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: AppColors.danger,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => _remove(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: item.productId))),
              child: SizedBox(width: 76, height: 95, child: AppImage(item.image, radius: 2)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [if (item.variant.isNotEmpty) item.variant, '@ ${rupiah(item.price)}'].join(' · '),
                    style: const TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      QuantityStepper(
                        compact: true,
                        value: item.quantity,
                        max: cart.canIncrease(item) ? item.quantity + 1 : item.quantity,
                        onChanged: (v) => cart.setQuantity(item.key, v),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rupiah(item.subtotal),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Hapus',
              onPressed: () => _remove(context),
              icon: const Icon(Icons.close, size: 20, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cart, required this.onCheckout});

  final CartProvider cart;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthProvider>().isLoggedIn;
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.rule))),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InfoRow('Subtotal (${cart.totalQuantity} barang)', rupiah(cart.subtotal), padding: EdgeInsets.zero),
              const SizedBox(height: 4),
              InfoRow('Ongkos kirim', rupiah(CartProvider.shippingCost), padding: EdgeInsets.zero),
              const SizedBox(height: 8),
              InfoRow('Total', rupiah(cart.total), bold: true, padding: EdgeInsets.zero),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: cart.syncing ? null : onCheckout,
                  child: Text(loggedIn ? 'Lanjut ke checkout' : 'Masuk untuk checkout'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
