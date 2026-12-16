import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../auth/server_settings.dart';
import 'customer_shell.dart';
import 'profile_forms.dart';

/// Halaman akun: profil, ganti password, alamat server & keluar.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: ListView(
        children: [
          if (user == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Belum masuk', style: text.headlineSmall),
                  const SizedBox(height: 6),
                  const Text(
                    'Masuk atau buat akun untuk checkout, menyimpan alamat, dan melacak pesanan.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(onPressed: () => openLogin(context), child: const Text('Masuk')),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                          child: const Text('Daftar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              child: Row(
                children: [
                  Avatar(user.name, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: text.titleLarge),
                        const SizedBox(height: 2),
                        Text(user.email, style: const TextStyle(color: AppColors.muted)),
                        if (user.phone?.isNotEmpty == true)
                          Text(user.phone!, style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const Divider(),
          if (user != null) ...[
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Edit profil'),
              subtitle: Text(
                user.address?.isNotEmpty == true ? user.address! : 'Nama, nomor HP & alamat pengiriman',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            ),
            const Divider(indent: 56),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Ganti password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
            ),
            const Divider(indent: 56),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Pesanan saya'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ordersVersion.value++;
                customerTab.value = CustomerTabs.orders;
              },
            ),
            const Divider(indent: 56),
          ],
          const ServerAddressTile(),
          const Divider(),
          if (user != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 8),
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
          const SizedBox(height: 24),
          const Center(child: Wordmark(size: 14, color: AppColors.faint)),
          const SizedBox(height: 4),
          const Center(child: Text('Versi 2.0', style: TextStyle(color: AppColors.faint, fontSize: 12))),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Baris pengaturan alamat server (ikut berubah saat alamat disimpan).
class ServerAddressTile extends StatelessWidget {
  const ServerAddressTile({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<ApiClient>();
    return ValueListenableBuilder<String>(
      valueListenable: api.baseUrlListenable,
      builder: (context, url, _) => ListTile(
        leading: const Icon(Icons.dns_outlined),
        title: const Text('Alamat server'),
        subtitle: Text(url),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showServerSettings(context),
      ),
    );
  }
}

Future<void> confirmLogout(BuildContext context) async {
  final isAdmin = context.read<AuthProvider>().isAdmin;
  final ok = await confirmDialog(
    context,
    title: 'Keluar dari akun?',
    message: isAdmin
        ? 'Sesi admin di perangkat ini akan diakhiri.'
        : 'Isi keranjang di perangkat ini akan dikosongkan.',
    confirmLabel: 'Keluar',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  await context.read<AuthProvider>().logout();
}
