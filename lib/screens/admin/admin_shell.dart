import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../customer/account_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_customers_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';
import 'dashboard_screen.dart';
import 'reports_screen.dart';

final adminTab = ValueNotifier<int>(0);

/// Kerangka panel admin: Dashboard, Pesanan, Produk, Kategori, Lainnya.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  @override
  void initState() {
    super.initState();
    adminTab.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: adminTab,
      builder: (context, index, _) => PopScope(
        canPop: index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) adminTab.value = 0;
        },
        child: Scaffold(
          body: IndexedStack(
            index: index,
            children: const [
              DashboardScreen(),
              AdminOrdersScreen(),
              AdminProductsScreen(),
              AdminCategoriesScreen(),
              _MoreScreen(),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.rule))),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => adminTab.value = i,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  selectedIcon: Icon(Icons.space_dashboard_rounded),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Pesanan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.checkroom_outlined),
                  selectedIcon: Icon(Icons.checkroom_rounded),
                  label: 'Produk',
                ),
                NavigationDestination(
                  icon: Icon(Icons.category_outlined),
                  selectedIcon: Icon(Icons.category_rounded),
                  label: 'Kategori',
                ),
                NavigationDestination(
                  icon: Icon(Icons.more_horiz),
                  selectedIcon: Icon(Icons.more_horiz),
                  label: 'Lainnya',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreScreen extends StatelessWidget {
  const _MoreScreen();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;

    void push(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: Row(
              children: [
                Avatar(user.name, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: text.titleLarge),
                      Text(user.email, style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 6),
                      const Tag('Administrator', color: AppColors.ink, filled: false),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: const Text('Pelanggan'),
            subtitle: const Text('Data pelanggan & jumlah pesanannya'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => push(const AdminCustomersScreen()),
          ),
          const Divider(indent: 56),
          ListTile(
            leading: const Icon(Icons.bar_chart_rounded),
            title: const Text('Laporan penjualan'),
            subtitle: const Text('Pendapatan, produk terlaris & ekspor Excel'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => push(const ReportsScreen()),
          ),
          const Divider(indent: 56),
          const ServerAddressTile(),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
              ),
              onPressed: () => confirmLogout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ),
        ],
      ),
    );
  }
}
