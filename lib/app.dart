import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/customer/customer_shell.dart';
import 'widgets/common.dart';

/// Navigator utama — dipakai untuk menutup semua halaman saat sesi berakhir.
final rootNavigatorKey = GlobalKey<NavigatorState>();

class RuangModeApp extends StatelessWidget {
  const RuangModeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ruang Mode',
      navigatorKey: rootNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _RootGate(),
    );
  }
}

/// Mengarahkan pengguna sesuai perannya — sama seperti redirect setelah login di web:
/// admin → panel admin, pelanggan / pengunjung → toko.
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.ready) return const _Splash();

    // Key hanya berdasarkan peran: tamu yang masuk sebagai pelanggan tetap di halaman
    // yang sama (mis. keranjang → langsung lanjut checkout), sedangkan pergantian
    // ke/dari admin membangun ulang seluruh tampilan.
    return KeyedSubtree(
      key: ValueKey(auth.isAdmin ? 'admin' : 'store'),
      child: auth.isAdmin ? const AdminShell() : const CustomerShell(),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Wordmark(size: 30)));
  }
}
