import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'register_screen.dart';
import 'server_settings.dart';

/// Buka halaman masuk. Mengembalikan true bila berhasil masuk.
Future<bool> openLogin(BuildContext context, {String? reason}) async {
  final result = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LoginScreen(reason: reason)));
  return result ?? false;
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.reason});

  final String? reason;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    try {
      await auth.login(_email.text, _password.text);
      if (!mounted) return;
      afterAuth(context, auth);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRegister() async {
    final ok = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const RegisterScreen(fromLogin: true)));
    if (ok == true && mounted) afterAuth(context, context.read<AuthProvider>());
  }

  void _fillDemo(String email) {
    setState(() {
      _email.text = email;
      _password.text = 'password';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        shape: const Border(),
        actions: [
          IconButton(
            tooltip: 'Alamat server',
            icon: const Icon(Icons.dns_outlined),
            onPressed: () => showServerSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Wordmark(size: 26),
                      const SizedBox(height: 28),
                      Text('Masuk', style: text.headlineMedium),
                      const SizedBox(height: 6),
                      Text(
                        widget.reason ?? 'Masuk untuk checkout dan melihat status pesananmu.',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 24),
                      if (_error != null) ...[
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCEDEA),
                            border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
                              const SizedBox(width: 10),
                              Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.danger))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                            return 'Format email tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                      ),
                      const SizedBox(height: 22),
                      LoadingButton(label: 'Masuk', loading: _loading, onPressed: _submit),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Belum punya akun?', style: TextStyle(color: AppColors.muted)),
                          TextButton(onPressed: _openRegister, child: const Text('Daftar')),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text('AKUN DEMO  ·  PASSWORD: password', style: formLabel()),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _fillDemo('rina@email.com'),
                              child: const Text('Pelanggan'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _fillDemo('admin@fashionstore.id'),
                              child: const Text('Admin'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Setelah masuk/daftar: tutup halaman auth. Admin kembali ke root (panel admin).
void afterAuth(BuildContext context, AuthProvider auth) {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (auth.isAdmin) {
    navigator.popUntil((route) => route.isFirst);
  } else if (navigator.canPop()) {
    navigator.pop(true);
  }
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text('Masuk sebagai ${auth.user!.name}')));
}
