import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../models/user.dart';
import '../../services/admin_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_view.dart';
import '../../widgets/paged_view.dart';
import '../../widgets/search_field.dart';

/// Daftar semua pesanan: cari nomor/nama pelanggan, filter status & pembayaran.
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String _search = '';
  String? _status;
  String? _payment;
  int _version = 0;

  void _reload() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    final admin = context.read<AdminService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                SearchField(hint: 'Cari nomor pesanan / nama pelanggan', onChanged: (v) => setState(() => _search = v)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _FilterMenu(
                        label: 'Status',
                        value: _status,
                        options: orderStatusLabels,
                        onChanged: (v) => setState(() => _status = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FilterMenu(
                        label: 'Pembayaran',
                        value: _payment,
                        options: paymentStatusLabels,
                        onChanged: (v) => setState(() => _payment = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.of(
            context,
          ).push<Order>(MaterialPageRoute(builder: (_) => const AdminCreateOrderScreen()));
          if (created != null && context.mounted) {
            _reload();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminOrderDetailScreen(orderId: created.id)));
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Pesanan manual'),
      ),
      body: PagedView<Order>(
        key: ValueKey('$_search|$_status|$_payment|$_version'),
        padding: const EdgeInsets.only(bottom: 96),
        fetch: (page) => admin.orders(page: page, search: _search, status: _status, paymentStatus: _payment),
        countLabel: (total) => '$total pesanan',
        empty: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Tidak ada pesanan',
          message: _search.isEmpty && _status == null && _payment == null
              ? 'Pesanan dari pelanggan akan muncul di sini.'
              : 'Tidak ada pesanan yang cocok dengan filter ini.',
          action: _status != null || _payment != null ? 'Hapus filter' : null,
          onAction: () => setState(() {
            _status = null;
            _payment = null;
          }),
        ),
        itemBuilder: (context, order, reload) => OrderRow(
          order: order,
          showCustomer: true,
          onTap: () async {
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminOrderDetailScreen(orderId: order.id)));
            reload();
          },
        ),
      ),
    );
  }
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({required this.label, required this.value, required this.options, required this.onChanged});

  final String label;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    return PopupMenuButton<String>(
      tooltip: 'Filter $label',
      onSelected: (v) => onChanged(v.isEmpty ? null : v),
      itemBuilder: (_) => [
        PopupMenuItem(value: '', child: Text('Semua ${label.toLowerCase()}')),
        for (final e in options.entries) PopupMenuItem(value: e.key, child: Text(e.value)),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : Colors.white,
          border: Border.all(color: active ? AppColors.ink : AppColors.ruleStrong),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                active ? options[value]! : '$label: semua',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.text),
              ),
            ),
            Icon(Icons.arrow_drop_down, color: active ? Colors.white : AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Detail pesanan + kontrol admin: ubah status, ubah pembayaran, hapus.
class AdminOrderDetailScreen extends StatefulWidget {
  const AdminOrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  late Future<Order> _future = context.read<AdminService>().order(widget.orderId);
  bool _busy = false;
  bool _stampNow = false;

  Future<void> _reload() async {
    final f = context.read<AdminService>().order(widget.orderId);
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _run(Future<Order> Function() action, String success, {bool stamp = false}) async {
    setState(() => _busy = true);
    try {
      final order = await action();
      if (!mounted) return;
      setState(() {
        _future = Future.value(order);
        _stampNow = stamp;
      });
      showSnack(context, success);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setStatus(Order order, String status) async {
    if (status == order.status) return;
    if (status == 'cancelled') {
      final ok = await confirmDialog(
        context,
        title: 'Batalkan pesanan?',
        message: [
          'Stok semua barang pada pesanan ini dikembalikan.',
          if (order.isPaid) 'Pembayaran akan ditandai dikembalikan (refund).',
          'Pesanan yang dibatalkan tidak bisa diaktifkan lagi.',
        ].join(' '),
        confirmLabel: 'Batalkan pesanan',
        cancelLabel: 'Kembali',
        destructive: true,
      );
      if (!ok) return;
    }
    if (!mounted) return;
    await _run(
      () => context.read<AdminService>().updateOrderStatus(order.id, status),
      'Status pesanan: ${orderStatusLabels[status]}',
      stamp: status == 'cancelled',
    );
  }

  Future<void> _setPayment(Order order, String status) async {
    if (status == order.paymentStatus) return;
    await _run(
      () => context.read<AdminService>().updatePaymentStatus(order.id, status),
      'Status pembayaran: ${paymentStatusLabels[status]}',
      stamp: status == 'paid',
    );
  }

  Future<void> _delete(Order order) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus pesanan?',
      message: order.isCancelled
          ? 'Pesanan ${order.orderNumber} akan dihapus permanen.'
          : 'Pesanan ${order.orderNumber} akan dihapus permanen dan stok barangnya dikembalikan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final message = await context.read<AdminService>().deleteOrder(order.id);
      if (!mounted) return;
      showSnack(context, message);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail pesanan'),
        bottom: _busy
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: AsyncView<Order>(
        future: _future,
        onRetry: _reload,
        builder: (context, order) => RefreshIndicator(
          onRefresh: _reload,
          child: OrderDetailBody(
            order: order,
            animateStamp: _stampNow,
            header: Column(
              children: [
                ListTile(
                  leading: Avatar(order.user?.name ?? '?', size: 40),
                  title: Text(order.user?.name ?? 'Pelanggan terhapus', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    [order.user?.email, order.user?.phone].whereType<String>().where((e) => e.isNotEmpty).join(' · '),
                  ),
                ),
                const SectionGap(),
              ],
            ),
            footer: _ManagePanel(
              order: order,
              busy: _busy,
              onStatus: (s) => _setStatus(order, s),
              onPayment: (s) => _setPayment(order, s),
              onDelete: () => _delete(order),
            ),
          ),
        ),
      ),
    );
  }
}

class _ManagePanel extends StatelessWidget {
  const _ManagePanel({
    required this.order,
    required this.busy,
    required this.onStatus,
    required this.onPayment,
    required this.onDelete,
  });

  final Order order;
  final bool busy;
  final ValueChanged<String> onStatus;
  final ValueChanged<String> onPayment;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final locked = order.isCancelled;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('UBAH STATUS PESANAN', style: formLabel(color: AppColors.text)),
          const SizedBox(height: 10),
          if (locked)
            const Text(
              'Pesanan sudah dibatalkan dan bersifat final, jadi status tidak bisa diubah lagi.',
              style: TextStyle(color: AppColors.muted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in orderStatusLabels.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: order.status == e.key,
                    onSelected: busy ? null : (_) => onStatus(e.key),
                  ),
              ],
            ),
          const SizedBox(height: 22),
          Text('UBAH STATUS PEMBAYARAN', style: formLabel(color: AppColors.text)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in paymentStatusLabels.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: order.paymentStatus == e.key,
                  onSelected: busy || locked ? null : (_) => onPayment(e.key),
                ),
            ],
          ),
          const SizedBox(height: 48),
          const Divider(),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
            ),
            onPressed: busy ? null : onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus pesanan'),
          ),
        ],
      ),
    );
  }
}

class _LineItem {
  _LineItem() : uid = _next++;

  static int _next = 0;
  final int uid;

  Product? product;
  int quantity = 1;
  String? size;
  String? color;
}

/// Buat pesanan manual untuk pelanggan (stok produk berkurang otomatis).
class AdminCreateOrderScreen extends StatefulWidget {
  const AdminCreateOrderScreen({super.key});

  @override
  State<AdminCreateOrderScreen> createState() => _AdminCreateOrderScreenState();
}

class _AdminCreateOrderScreenState extends State<AdminCreateOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  late Future<(List<AppUser>, List<Product>)> _options = _loadOptions();
  AppUser? _customer;
  final _lines = <_LineItem>[_LineItem()];
  final _shipping = TextEditingController(text: '15000');
  final _discount = TextEditingController(text: '0');
  final _address = TextEditingController();
  final _notes = TextEditingController();
  String _method = 'cod';
  bool _loading = false;

  Future<(List<AppUser>, List<Product>)> _loadOptions() async {
    final admin = context.read<AdminService>();
    final results = await Future.wait([admin.allCustomers(), admin.productsInStock()]);
    return (results[0] as List<AppUser>, results[1] as List<Product>);
  }

  @override
  void dispose() {
    for (final c in [_shipping, _discount, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _subtotal => _lines.fold(0, (s, l) => s + (l.product?.effectivePrice ?? 0) * l.quantity);
  double get _shippingValue => double.tryParse(_shipping.text) ?? 0;
  double get _discountValue => double.tryParse(_discount.text) ?? 0;
  double get _total => _subtotal + _shippingValue - _discountValue;

  /// Jumlah unit produk yang sama di semua baris (stok dihitung gabungan).
  int _qtyOf(int productId, {_LineItem? except}) => _lines
      .where((l) => l != except && l.product?.id == productId)
      .fold(0, (s, l) => s + l.quantity);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_lines.any((l) => l.product == null)) {
      showSnack(context, 'Pilih produk untuk setiap baris', error: true);
      return;
    }
    for (final l in _lines) {
      final p = l.product!;
      if ((p.sizes.length > 1 && l.size == null) || (p.colors.length > 1 && l.color == null)) {
        showSnack(context, 'Pilih ukuran & warna untuk ${p.name}', error: true);
        return;
      }
      if (_qtyOf(p.id) > p.stock) {
        showSnack(context, 'Stok ${p.name} hanya ${p.stock}', error: true);
        return;
      }
    }
    if (_total < 0) {
      showSnack(context, 'Diskon tidak boleh melebihi subtotal + ongkir', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final order = await context.read<AdminService>().createOrder({
        'user_id': _customer!.id,
        'items': [
          for (final l in _lines) {'product_id': l.product!.id, 'quantity': l.quantity, 'size': l.size, 'color': l.color},
        ],
        'shipping_cost': _shippingValue,
        'discount': _discountValue,
        'payment_method': _method,
        'shipping_address': _address.text.trim(),
        'notes': _notes.text.trim(),
      });
      if (!mounted) return;
      showSnack(context, 'Pesanan ${order.orderNumber} dibuat');
      Navigator.pop(context, order);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)];

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan manual')),
      body: AsyncView<(List<AppUser>, List<Product>)>(
        future: _options,
        onRetry: () => setState(() => _options = _loadOptions()),
        builder: (context, options) {
          final (customers, products) = options;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                FormSection(
                  'Pelanggan',
                  child: DropdownButtonFormField<AppUser>(
                    initialValue: _customer,
                    isExpanded: true,
                    decoration: const InputDecoration(hintText: 'Pilih pelanggan'),
                    items: [
                      for (final c in customers)
                        DropdownMenuItem(
                          value: c,
                          child: Text('${c.name} · ${c.email}', overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    validator: (v) => v == null ? 'Pilih pelanggan' : null,
                    onChanged: (c) => setState(() {
                      _customer = c;
                      if (_address.text.trim().isEmpty) _address.text = c?.address ?? '';
                    }),
                  ),
                ),
                FormSection(
                  'Barang',
                  trailing: TextButton.icon(
                    onPressed: () => setState(() => _lines.add(_LineItem())),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah baris'),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _lines.length; i++) ...[
                        if (i > 0) const Divider(height: 32),
                        KeyedSubtree(key: ValueKey(_lines[i].uid), child: _lineEditor(_lines[i], products, i)),
                      ],
                    ],
                  ),
                ),
                FormSection(
                  'Pembayaran & pengiriman',
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _method,
                        decoration: const InputDecoration(labelText: 'Metode pembayaran'),
                        items: [
                          for (final e in paymentMethodLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                        ],
                        onChanged: (v) => setState(() => _method = v!),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _shipping,
                              keyboardType: TextInputType.number,
                              inputFormatters: money,
                              decoration: const InputDecoration(labelText: 'Ongkir', prefixText: 'Rp '),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _discount,
                              keyboardType: TextInputType.number,
                              inputFormatters: money,
                              decoration: const InputDecoration(labelText: 'Diskon', prefixText: 'Rp '),
                              onChanged: (_) => setState(() {}),
                              validator: (_) => _total < 0 ? 'Melebihi total' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _address,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: 'Alamat pengiriman'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notes,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.copyYellow,
                      border: Border.all(color: AppColors.copyRule),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Column(
                      children: [
                        InfoRow('Subtotal', rupiah(_subtotal)),
                        InfoRow('Ongkos kirim', rupiah(_shippingValue)),
                        InfoRow('Diskon', '- ${rupiah(_discountValue)}'),
                        const Divider(color: AppColors.copyRule, height: 16),
                        InfoRow('Total', rupiah(_total < 0 ? 0 : _total), bold: true),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Text(
                    'Pesanan manual tercatat Menunggu / Belum Bayar dan langsung mengurangi stok.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: BottomActionBar(
        child: LoadingButton(label: 'Simpan pesanan', loading: _loading, onPressed: _submit),
      ),
    );
  }

  Widget _lineEditor(_LineItem line, List<Product> products, int index) {
    final p = line.product;
    final maxQty = p == null ? 1 : (p.stock - _qtyOf(p.id, except: line)).clamp(1, p.stock);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: p?.id,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Produk ${index + 1}'),
                items: [
                  for (final prod in products)
                    DropdownMenuItem(
                      value: prod.id,
                      child: Text('${prod.name} · stok ${prod.stock}', overflow: TextOverflow.ellipsis),
                    ),
                ],
                validator: (v) => v == null ? 'Pilih produk' : null,
                onChanged: (id) => setState(() {
                  line.product = products.firstWhere((e) => e.id == id);
                  line.quantity = 1;
                  line.size = line.product!.sizes.length == 1 ? line.product!.sizes.first : null;
                  line.color = line.product!.colors.length == 1 ? line.product!.colors.first : null;
                }),
              ),
            ),
            if (_lines.length > 1)
              IconButton(
                tooltip: 'Hapus baris',
                onPressed: () => setState(() => _lines.removeAt(index)),
                icon: const Icon(Icons.remove_circle_outline, color: AppColors.danger),
              ),
          ],
        ),
        if (p != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              if (p.sizes.isNotEmpty) ...[
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('size-${p.id}'),
                    initialValue: line.size,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Ukuran'),
                    items: [for (final s in p.sizes) DropdownMenuItem(value: s, child: Text(s))],
                    validator: (v) => v == null ? 'Pilih' : null,
                    onChanged: (v) => line.size = v,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (p.colors.isNotEmpty)
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('color-${p.id}'),
                    initialValue: line.color,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Warna'),
                    items: [
                      for (final c in p.colors)
                        DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)),
                    ],
                    validator: (v) => v == null ? 'Pilih' : null,
                    onChanged: (v) => line.color = v,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              QuantityStepper(
                compact: true,
                value: line.quantity.clamp(1, maxQty),
                max: maxQty,
                onChanged: (v) => setState(() => line.quantity = v),
              ),
              const SizedBox(width: 12),
              Text('@ ${rupiah(p.effectivePrice)}', style: const TextStyle(color: AppColors.muted)),
              const Spacer(),
              Text(
                rupiah(p.effectivePrice * line.quantity),
                style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
