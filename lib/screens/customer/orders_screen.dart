import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../services/store_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_view.dart';
import '../../widgets/paged_view.dart';
import '../auth/login_screen.dart';
import 'customer_shell.dart';
import 'order_detail_screen.dart';

/// Riwayat pesanan milik pelanggan yang login (10 per halaman).
/// Dimuat ulang setiap kali tab dibuka agar status dari admin langsung terlihat.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final store = context.read<StoreService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan saya')),
      body: !auth.isLoggedIn
          ? EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Masuk untuk melihat pesanan',
              message: 'Riwayat dan status pesanan tersimpan di akunmu.',
              action: 'Masuk',
              onAction: () => openLogin(context),
            )
          : ValueListenableBuilder<int>(
              valueListenable: ordersVersion,
              builder: (context, version, _) => PagedView<Order>(
                key: ValueKey('orders-${auth.user?.id}-$version'),
                fetch: (page) => store.myOrders(page: page),
                countLabel: (total) => '$total pesanan',
                empty: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada pesanan',
                  message: 'Pesanan yang kamu buat akan muncul di sini beserta statusnya.',
                  action: 'Mulai belanja',
                  onAction: () => customerTab.value = CustomerTabs.catalog,
                ),
                itemBuilder: (context, order, reload) => OrderRow(
                  order: order,
                  onTap: () async {
                    await Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id, initial: order)));
                    reload();
                  },
                ),
              ),
            ),
    );
  }
}
