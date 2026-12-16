import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/cart_provider.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'home_screen.dart';
import 'orders_screen.dart';

/// Tab aktif di halaman toko. Bisa diubah dari layar mana pun,
/// mis. tombol "Lihat" setelah menambah produk ke keranjang.
final customerTab = ValueNotifier<int>(0);

/// Naik setiap kali daftar pesanan perlu dimuat ulang
/// (pesanan baru, pesanan dibatalkan, atau tab Pesanan dibuka).
final ordersVersion = ValueNotifier<int>(0);

class CustomerTabs {
  static const home = 0;
  static const catalog = 1;
  static const cart = 2;
  static const orders = 3;
  static const account = 4;
}

/// Pindah ke tab tertentu dan tutup semua halaman di atasnya.
void goToTab(BuildContext context, int tab) {
  Navigator.of(context).popUntil((route) => route.isFirst);
  customerTab.value = tab;
}

/// Kerangka toko pelanggan dengan navigasi bawah.
class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key});

  @override
  Widget build(BuildContext context) {
    final cartQty = context.select<CartProvider, int>((c) => c.totalQuantity);

    return ValueListenableBuilder<int>(
      valueListenable: customerTab,
      builder: (context, index, _) => PopScope(
        // Tombol Back di tab selain Beranda kembali ke Beranda dulu, bukan keluar aplikasi
        canPop: index == CustomerTabs.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) customerTab.value = CustomerTabs.home;
        },
        child: Scaffold(
          body: IndexedStack(
            index: index,
            children: const [HomeScreen(), CatalogScreen(), CartScreen(), OrdersScreen(), AccountScreen()],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE2E4EB)))),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) {
                if (i == CustomerTabs.orders) ordersVersion.value++;
                customerTab.value = i;
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Beranda',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: 'Katalog',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: cartQty > 0,
                    label: Text('$cartQty'),
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: cartQty > 0,
                    label: Text('$cartQty'),
                    child: const Icon(Icons.shopping_bag_rounded),
                  ),
                  label: 'Keranjang',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Pesanan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Akun',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
