import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/order.dart';
import '../../services/store_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_view.dart';
import 'customer_shell.dart';

/// Detail pesanan pelanggan. Bila [justPlaced] = true, halaman ini menjadi
/// konfirmasi setelah checkout (stempel LUNAS dicap untuk pembayaran online).
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId, this.initial, this.justPlaced = false});

  final int orderId;
  final Order? initial;
  final bool justPlaced;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<Order> _future = context.read<StoreService>().order(widget.orderId);
  bool _cancelling = false;
  bool _stampNow = false;

  Future<void> _reload() async {
    final f = context.read<StoreService>().order(widget.orderId);
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _cancel(Order order) async {
    final ok = await confirmDialog(
      context,
      title: 'Batalkan pesanan?',
      message: 'Pesanan ${order.orderNumber} akan dibatalkan dan tidak bisa diaktifkan lagi.',
      confirmLabel: 'Batalkan pesanan',
      cancelLabel: 'Kembali',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _cancelling = true);
    try {
      final updated = await context.read<StoreService>().cancelOrder(order.id);
      ordersVersion.value++;
      if (!mounted) return;
      setState(() {
        _future = Future.value(updated);
        _stampNow = true;
      });
      showSnack(context, 'Pesanan dibatalkan');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
      _reload();
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.justPlaced ? 'Pesanan dibuat' : 'Detail pesanan'),
        bottom: _cancelling
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: AsyncView<Order>(
        future: _future,
        initialData: widget.initial,
        onRetry: _reload,
        builder: (context, order) => RefreshIndicator(
          onRefresh: _reload,
          child: OrderDetailBody(
            order: order,
            animateStamp: widget.justPlaced || _stampNow,
            header: widget.justPlaced && !order.isCancelled ? _PlacedHeader(order: order) : null,
            footer: order.canCancel
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Pesanan yang belum diproses toko masih bisa dibatalkan.',
                          style: TextStyle(color: AppColors.muted, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
                          ),
                          onPressed: _cancelling ? null : () => _cancel(order),
                          child: const Text('Batalkan pesanan'),
                        ),
                      ],
                    ),
                  )
                : null,
          ),
        ),
      ),
      bottomNavigationBar: widget.justPlaced
          ? BottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => goToTab(context, CustomerTabs.orders),
                      child: const Text('Pesanan saya'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => goToTab(context, CustomerTabs.home),
                      child: const Text('Belanja lagi'),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}

class _PlacedHeader extends StatelessWidget {
  const _PlacedHeader({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final message = order.isOnlinePayment
        ? 'Pembayaran tercatat lunas. Toko sedang menyiapkan pesananmu.'
        : 'Pesanan menunggu diproses toko. Bayar tunai ke kurir saat barang tiba.';
    return Container(
      color: AppColors.inkSoft,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, color: AppColors.ink, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Terima kasih, pesanan diterima', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(message, style: const TextStyle(color: AppColors.text, fontSize: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
