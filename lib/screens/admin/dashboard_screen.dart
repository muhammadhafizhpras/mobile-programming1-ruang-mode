import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/order_view.dart';
import 'admin_customers_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';
import 'admin_shell.dart';

/// Dashboard admin: rekap toko, pesanan terbaru, stok menipis & sebaran kategori.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<DashboardData> _future = context.read<AdminService>().dashboard();

  @override
  void initState() {
    super.initState();
    adminTab.addListener(_onTab);
  }

  @override
  void dispose() {
    adminTab.removeListener(_onTab);
    super.dispose();
  }

  // Muat ulang saat kembali ke tab Dashboard agar angka selalu terbaru
  void _onTab() {
    if (adminTab.value == 0) _reload();
  }

  Future<void> _reload() async {
    final f = context.read<AdminService>().dashboard();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().user?.name ?? 'Admin';
    final today = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Wordmark(size: 20),
        actions: [IconButton(tooltip: 'Muat ulang', onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      body: AsyncView<DashboardData>(
        future: _future,
        onRetry: _reload,
        builder: (context, data) {
          final s = data.stats;
          final maxCat = data.topCategories.fold<int>(1, (m, c) => (c['total'] as num? ?? 0).toInt() > m ? (c['total'] as num).toInt() : m);
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Halo, $name', style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 2),
                      Text(today, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _RekapSheet(
                    cells: [
                      ('Pendapatan lunas', rupiah((s['total_revenue'] as num?) ?? 0), null),
                      ('Pesanan', number((s['total_orders'] as num?) ?? 0), () => adminTab.value = 1),
                      ('Produk', number((s['total_products'] as num?) ?? 0), () => adminTab.value = 2),
                      ('Pelanggan', number((s['total_customers'] as num?) ?? 0), () => _open(const AdminCustomersScreen())),
                    ],
                  ),
                ),
                SectionHeader('Pesanan terbaru', action: 'Semua', onAction: () => adminTab.value = 1),
                const Divider(),
                if (data.recentOrders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada pesanan.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final o in data.recentOrders) ...[
                  OrderRow(
                    order: o,
                    showCustomer: true,
                    onTap: () => _open(AdminOrderDetailScreen(orderId: o.id)),
                  ),
                  const Divider(indent: 16),
                ],
                SectionHeader('Stok menipis', trailing: data.lowStock.isEmpty ? null : '≤ 10'),
                const Divider(),
                if (data.lowStock.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Semua stok di atas 10.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final p in data.lowStock) ...[
                  ListTile(
                    leading: SizedBox(width: 40, height: 50, child: AppImage(p.image, radius: 2)),
                    title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(p.category?.name ?? p.sku),
                    trailing: Text(
                      '${p.stock}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        fontFeatures: tabular,
                        color: p.stock <= 5 ? AppColors.danger : AppColors.warning,
                      ),
                    ),
                    onTap: () => _open(AdminProductDetailScreen(productId: p.id)),
                  ),
                  const Divider(indent: 72),
                ],
                const SectionHeader('Produk per kategori'),
                const Divider(),
                const SizedBox(height: 6),
                for (final c in data.topCategories)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w600))),
                            Text(
                              '${c['total']} produk',
                              style: const TextStyle(color: AppColors.muted, fontFeatures: tabular),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: ((c['total'] as num?) ?? 0) / maxCat,
                          minHeight: 6,
                          color: AppColors.ink,
                          backgroundColor: AppColors.rule,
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

/// Rekap angka toko di lembar salinan kuning, dibagi garis seperti formulir.
class _RekapSheet extends StatelessWidget {
  const _RekapSheet({required this.cells});

  final List<(String, String, VoidCallback?)> cells;

  @override
  Widget build(BuildContext context) {
    Widget cell((String, String, VoidCallback?) c, {required bool right, required bool bottom}) => Expanded(
      child: InkWell(
        onTap: c.$3,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              right: right ? const BorderSide(color: AppColors.copyRule) : BorderSide.none,
              bottom: bottom ? const BorderSide(color: AppColors.copyRule) : BorderSide.none,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(c.$1.toUpperCase(), style: formLabel(size: 11.5, color: AppColors.notaRed))),
                  if (c.$3 != null) const Icon(Icons.chevron_right, size: 16, color: AppColors.muted),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  c.$2,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontFeatures: tabular),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.copyYellow,
        border: Border.all(color: AppColors.copyRule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [cell(cells[0], right: true, bottom: true), cell(cells[1], right: false, bottom: true)],
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [cell(cells[2], right: true, bottom: false), cell(cells[3], right: false, bottom: false)],
            ),
          ),
        ],
      ),
    );
  }
}
