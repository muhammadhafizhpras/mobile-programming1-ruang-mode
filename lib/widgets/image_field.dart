import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import 'app_image.dart';

/// Nilai field gambar: file baru dari galeri/kamera, atau URL eksternal.
class ImageValue {
  const ImageValue({this.file, this.url});

  final UploadFile? file;
  final String? url;
}

/// Field form untuk memilih gambar (galeri / kamera / URL), dengan pratinjau.
class ImageField extends StatefulWidget {
  const ImageField({super.key, this.currentUrl, required this.onChanged, this.aspectRatio = 4 / 5});

  final String? currentUrl;
  final ValueChanged<ImageValue> onChanged;
  final double aspectRatio;

  @override
  State<ImageField> createState() => _ImageFieldState();
}

class _ImageFieldState extends State<ImageField> {
  Uint8List? _bytes;
  String? _url;

  Future<void> _pick(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1400, imageQuality: 85);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.lengthInBytes > 2 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ukuran gambar maksimal 2 MB')));
      }
      return;
    }
    setState(() {
      _bytes = bytes;
      _url = null;
    });
    widget.onChanged(
      ImageValue(
        file: UploadFile(bytes: bytes, filename: picked.name),
      ),
    );
  }

  Future<void> _enterUrl() async {
    final controller = TextEditingController(text: _url ?? '');
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('URL Gambar'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'https://...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Pakai'),
          ),
        ],
      ),
    );
    if (url == null || url.isEmpty) return;
    setState(() {
      _url = url;
      _bytes = null;
    });
    widget.onChanged(ImageValue(url: url));
  }

  @override
  Widget build(BuildContext context) {
    final Widget preview = _bytes != null
        ? Image.memory(_bytes!, fit: BoxFit.cover)
        : AppImage(_url ?? widget.currentUrl, icon: Icons.add_photo_alternate_outlined);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: preview),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Gambar', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              const Text('JPG/PNG/WEBP, maks. 2 MB', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Galeri'),
                    onPressed: () => _pick(ImageSource.gallery),
                  ),
                  if (!kIsWeb)
                    ActionChip(
                      avatar: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Kamera'),
                      onPressed: () => _pick(ImageSource.camera),
                    ),
                  ActionChip(avatar: const Icon(Icons.link, size: 18), label: const Text('URL'), onPressed: _enterUrl),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
