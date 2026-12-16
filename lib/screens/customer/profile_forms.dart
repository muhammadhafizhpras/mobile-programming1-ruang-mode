import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/ui.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

/// Edit nama, no. HP & alamat (StoreController@updateProfile).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _user = context.read<AuthProvider>().user!;
  late final _name = TextEditingController(text: _user.name);
  late final _phone = TextEditingController(text: _user.phone ?? '');
  late final _address = TextEditingController(text: _user.address ?? '');
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final message = await context.read<AuthProvider>().updateProfile(
        name: _name.text.trim(),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
      );
      if (!mounted) return;
      showSnack(context, message);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            TextFormField(
              initialValue: _user.email,
              enabled: false,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Username wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(14)],
              decoration: const InputDecoration(
                labelText: 'No. telepon',
                hintText: '08xxxxxxxxxx',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _address,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Alamat',
                helperText: 'Dipakai otomatis sebagai alamat pengiriman saat checkout',
                prefixIcon: Icon(Icons.home_outlined),
              ),
            ),
            const SizedBox(height: 20),
            LoadingButton(label: 'Simpan perubahan', loading: _loading, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

/// Ganti password: verifikasi password lama, password baru min. 6 karakter.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _currentError;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _currentError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final message = await context.read<AuthProvider>().changePassword(_current.text, _password.text, _confirm.text);
      if (!mounted) return;
      showSnack(context, message);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      final field = e.fieldError('current_password');
      if (field != null) {
        setState(() => _currentError = field);
        _formKey.currentState!.validate();
      } else {
        showSnack(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toggle = IconButton(
      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
      onPressed: () => setState(() => _obscure = !_obscure),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Ganti password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            TextFormField(
              controller: _current,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Password saat ini',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: toggle,
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : _currentError,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              decoration: const InputDecoration(
                labelText: 'Password baru',
                helperText: 'Minimal 6 karakter, kombinasi huruf dan angka',
                prefixIcon: Icon(Icons.lock_reset_outlined),
              ),
              validator: (v) {
                if (v == null || v.length < 6) return 'Password minimal 6 karakter';
                if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
                  return 'Password harus kombinasi huruf dan angka';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              decoration: const InputDecoration(
                labelText: 'Ulangi password baru',
                prefixIcon: Icon(Icons.lock_reset_outlined),
              ),
              validator: (v) => v != _password.text ? 'Konfirmasi password tidak sama' : null,
            ),
            const SizedBox(height: 20),
            LoadingButton(label: 'Ubah password', loading: _loading, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
