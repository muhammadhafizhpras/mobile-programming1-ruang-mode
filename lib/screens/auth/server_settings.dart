import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// Dialog untuk mengatur alamat server Laravel.
/// Emulator Android: http://10.0.2.2:8100 — HP fisik: http://IP-LAPTOP:8100
Future<void> showServerSettings(BuildContext context) {
  return showDialog(context: context, builder: (_) => const _ServerSettingsDialog());
}

class _ServerSettingsDialog extends StatefulWidget {
  const _ServerSettingsDialog();

  @override
  State<_ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<_ServerSettingsDialog> {
  late final ApiClient _api = context.read<ApiClient>();
  late final _controller = TextEditingController(text: _api.baseUrl);
  bool _testing = false;
  String? _result;
  bool _ok = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final previous = _api.baseUrl;
    setState(() {
      _testing = true;
      _result = null;
    });
    await _api.setBaseUrl(_controller.text);
    try {
      await _api.get('/categories');
      _ok = true;
      _result = 'Terhubung ke ${_api.baseUrl}';
    } catch (e) {
      _ok = false;
      _result = e.toString();
      await _api.setBaseUrl(previous);
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _save() async {
    await _api.setBaseUrl(_controller.text);
    if (!mounted) return;
    Navigator.pop(context);
    showSnack(context, 'Alamat server disimpan: ${_api.baseUrl}');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alamat Server'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(hintText: 'http://10.0.2.2:8100'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Server online: http://licansta.store\nEmulator + laptop: http://10.0.2.2:8100\nHP + laptop (Wi-Fi sama): http://<IP-laptop>:8100',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (_result != null) ...[
            const SizedBox(height: 12),
            Text(_result!, style: TextStyle(fontSize: 13, color: _ok ? AppColors.success : AppColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => _controller.text = ApiClient.defaultBaseUrl, child: const Text('Bawaan')),
        TextButton(
          onPressed: _testing ? null : _test,
          child: _testing
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Tes'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
