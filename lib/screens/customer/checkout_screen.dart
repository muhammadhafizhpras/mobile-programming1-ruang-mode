import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/store_service.dart';
import '../../widgets/common.dart';
import '../../widgets/nota.dart';
import '../../widgets/status_badge.dart';
import 'customer_shell.dart';
import 'order_detail_screen.dart';

/// Checkout: alamat pengiriman (terisi dari profil), metode pembayaran, catatan,
/// dan nota ringkasan dengan harga terbaru dari server.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _savedAddress = context.read<AuthProvider>().user?.address?.trim() ?? '';
  late final _address = TextEditingController(text: _savedAddress);
  final _notes = TextEditingController();
  late bool _saveAddress = _savedAddress.isEmpty;
  String _method = 'transfer';
  bool _loading = false;
  List<String> _changes = const [];

  static const _methods = [
    ('transfer', 'Transfer Bank', 'Nomor Virtual Account langsung terbit, otomatis lunas'),
    ('e-wallet', 'E-Wallet', 'GoPay / OVO / DANA, otomatis lunas'),
    ('cod', 'Bayar di Tempat (COD)', 'Bayar tunai ke kurir saat barang diterima'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _sync() async {
    final cart = context.read<CartProvider>();
    try {
      final result = await cart.sync(context.read<StoreService>().productOnly);
      if (!mounted) return;
      setState(() => _changes = result.changes);
      if (cart.isEmpty) {
        Navigator.of(context).pop();
        showSnack(context, 'Produk di keranjang sudah tidak tersedia.', error: true);
      }
    } on ApiException {
      // Server akan memeriksa ulang harga & stok saat pesanan dibuat
    }
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    final cart = context.read<CartProvider>();
    final auth = context.read<AuthProvider>();
    final address = _address.text.trim();
    setState(() => _loading = true);
    try {
      final order = await context.read<StoreService>().placeOrder(
        items: cart.items,
        shippingAddress: address,
        paymentMethod: _method,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      cart.clear();
      ordersVersion.value++;

      if (_saveAddress && address != _savedAddress && auth.user != null) {
        auth.updateProfile(name: auth.user!.name, phone: auth.user!.phone, address: address).catchError((_) => '');
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id, initial: order, justPlaced: true)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.message, error: true);
      // Stok/harga mungkin berubah — cocokkan ulang supaya nota menampilkan data terbaru
      if (e.statusCode == 422) _sync();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        bottom: cart.syncing
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (_changes.isNotEmpty)
              Container(
                color: AppColors.copyYellow,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Text(_changes.join('\n'), style: const TextStyle(fontSize: 13.5)),
              ),
            FormSection(
              'Alamat pengiriman',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _address,
                    maxLines: 3,
                    minLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Nama jalan, nomor rumah, kota, kode pos'),
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? 'Tulis alamat lengkap (minimal 10 karakter) agar kurir tidak tersesat.'
                        : null,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_address.text.trim() != _savedAddress)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _saveAddress,
                      onChanged: (v) => setState(() => _saveAddress = v ?? false),
                      title: const Text('Simpan sebagai alamat di profil'),
                    ),
                ],
              ),
            ),
            FormSection(
              'Metode pembayaran',
              child: RadioGroup<String>(
                groupValue: _method,
                onChanged: (v) => setState(() => _method = v ?? _method),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.ruleStrong),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _methods.length; i++) ...[
                        if (i > 0) const Divider(),
                        RadioListTile<String>(
                          value: _methods[i].$1,
                          title: Text(_methods[i].$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(_methods[i].$3),
                          secondary: Icon(
                            paymentMethodIcon(_methods[i].$1),
                            color: _method == _methods[i].$1 ? AppColors.ink : AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            FormSection(
              'Catatan untuk penjual',
              child: TextFormField(
                controller: _notes,
                maxLines: 2,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Opsional, mis. warna cadangan bila stok habis'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: NotaSheet(
                title: 'NOTA PESANAN',
                date: DateTime.now(),
                lines: [
                  for (final item in cart.items)
                    NotaLine(
                      qty: item.quantity,
                      title: item.name,
                      subtitle: [if (item.variant.isNotEmpty) item.variant, '@ ${number(item.price)}'].join(' · '),
                      amount: item.subtotal,
                    ),
                ],
                summary: [
                  ('Subtotal', number(cart.subtotal)),
                  ('Ongkos kirim', number(CartProvider.shippingCost)),
                ],
                total: cart.total,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: LoadingButton(
          label: 'Buat pesanan · ${rupiah(cart.total)}',
          loading: _loading,
          onPressed: cart.isEmpty || cart.syncing ? null : _placeOrder,
        ),
      ),
    );
  }
}
