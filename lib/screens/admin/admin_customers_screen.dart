import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/user.dart';
import '../../services/admin_service.dart';
import '../../widgets/common.dart';
import '../../widgets/paged_view.dart';
import '../../widgets/search_field.dart';

/// Manajemen pelanggan: cari nama/email/HP, lihat jumlah pesanan, CRUD.
class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  String _search = '';
  int _version = 0;

  Future<void> _open([AppUser? customer]) async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => CustomerFormScreen(customer: customer)));
    if (saved == true) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.read<AdminService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pelanggan'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SearchField(hint: 'Cari nama, email, atau no. HP', onChanged: (v) => setState(() => _search = v)),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Pelanggan'),
      ),
      body: PagedView<AppUser>(
        key: ValueKey('$_search|$_version'),
        padding: const EdgeInsets.only(bottom: 96),
        fetch: (page) => admin.customers(page: page, search: _search),
        countLabel: (total) => '$total pelanggan',
        empty: const EmptyState(icon: Icons.people_outline, title: 'Pelanggan tidak ditemukan'),
        itemBuilder: (context, u, _) => ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          leading: Avatar(u.name),
          title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            [u.email, if (u.phone?.isNotEmpty == true) u.phone!].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            '${u.ordersCount ?? 0} pesanan',
            style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: tabular),
          ),
          onTap: () => _open(u),
        ),
      ),
    );
  }
}

class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({super.key, this.customer});

  final AppUser? customer;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _u = widget.customer;
  late final _name = TextEditingController(text: _u?.name ?? '');
  late final _email = TextEditingController(text: _u?.email ?? '');
  final _password = TextEditingController();
  late final _phone = TextEditingController(text: _u?.phone ?? '');
  late final _address = TextEditingController(text: _u?.address ?? '');
  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _phone, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final msg = await context.read<AdminService>().saveCustomer(
        id: _u?.id,
        data: {
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          if (_password.text.isNotEmpty) 'password': _password.text,
        },
      );
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      _formKey.currentState!.validate();
      if (e.errors.isEmpty) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus pelanggan?',
      message: '"${_u!.name}" beserta ${_u.ordersCount ?? 0} pesanannya akan dihapus permanen.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<AdminService>().deleteCustomer(_u.id);
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(
        title: Text(_u == null ? 'Tambah pelanggan' : 'Edit pelanggan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama *', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : _error?.fieldError('name'),
            ),
            gap,
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email *', prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) {
                if (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) return 'Email tidak valid';
                return _error?.fieldError('email');
              },
            ),
            gap,
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: _u == null ? 'Password *' : 'Password baru',
                helperText: _u == null ? 'Minimal 6 karakter' : 'Kosongkan bila tidak ingin mengubah password',
                prefixIcon: const Icon(Icons.lock_outline),
              ),
              validator: (v) {
                if (_u == null && (v == null || v.length < 6)) return 'Password minimal 6 karakter';
                if (_u != null && v != null && v.isNotEmpty && v.length < 6) return 'Password minimal 6 karakter';
                return _error?.fieldError('password');
              },
            ),
            gap,
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(14)],
              decoration: const InputDecoration(labelText: 'No. telepon', prefixIcon: Icon(Icons.phone_outlined)),
              validator: (_) => _error?.fieldError('phone'),
            ),
            gap,
            TextFormField(
              controller: _address,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Alamat', prefixIcon: Icon(Icons.home_outlined)),
            ),
            if (_u != null) ...[
              gap,
              InfoRow('Total pesanan', '${_u.ordersCount ?? 0}'),
              const SizedBox(height: 40),
              const Divider(),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
                ),
                onPressed: _loading ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus pelanggan'),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: LoadingButton(label: 'Simpan pelanggan', loading: _loading, onPressed: _save),
      ),
    );
  }
}
