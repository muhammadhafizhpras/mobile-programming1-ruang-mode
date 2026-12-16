import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// Logotipe "RUANG MODE" — huruf rapat berwarna tinta, tanpa ikon tempelan.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 20, this.color = AppColors.ink});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ruang Mode',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'RUANG'),
            TextSpan(
              text: ' MODE',
              style: TextStyle(color: color.withValues(alpha: 0.55)),
            ),
          ],
        ),
        style: TextStyle(
          fontFamily: condensedFont,
          fontWeight: FontWeight.w800,
          fontSize: size,
          letterSpacing: size * 0.06,
          color: color,
          height: 1,
        ),
      ),
    );
  }
}

/// Inisial nama di kotak tinta (dipakai untuk profil & daftar pelanggan).
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.inkSoft, borderRadius: BorderRadius.circular(size * 0.14)),
      child: Text(
        initials(name),
        style: TextStyle(
          fontFamily: condensedFont,
          color: AppColors.ink,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.44,
        ),
      ),
    );
  }
}

/// Judul bagian + aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.action, this.onAction, this.padding});

  final String title;
  final String? trailing;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(16, 28, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: title,
                children: [
                  if (trailing != null)
                    TextSpan(
                      text: '  $trailing',
                      style: const TextStyle(color: AppColors.faint, fontWeight: FontWeight.w600),
                    ),
                ],
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

/// Label bagian formulir: huruf kapital rapat, seperti judul kolom pada nota.
class FormSection extends StatelessWidget {
  const FormSection(this.title, {super.key, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title.toUpperCase(), style: formLabel(size: 13, color: AppColors.text))),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Harga efektif + harga normal dicoret bila diskon.
class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.price, this.originalPrice, this.size = 15, this.singleLine = false});

  final double price;
  final double? originalPrice;
  final double size;

  /// Satu baris saja (harga coret dipotong bila tidak muat) — dipakai di kartu produk.
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final showOriginal = originalPrice != null && originalPrice! > price;
    final main = Text(
      rupiah(price),
      maxLines: 1,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: showOriginal ? AppColors.notaRed : AppColors.text,
        fontFeatures: tabular,
      ),
    );
    final original = showOriginal
        ? Text(
            rupiah(originalPrice!),
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              fontSize: size * 0.82,
              color: AppColors.faint,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.faint,
              fontFeatures: tabular,
            ),
          )
        : null;
    if (singleLine) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [main, if (original != null) ...[const SizedBox(width: 6), Flexible(child: original)]],
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 8,
      children: [main, ?original],
    );
  }
}

/// Baris "label ........ nilai" untuk tabel keterangan.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.bold = false, this.valueColor, this.padding});

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: TextStyle(
                color: bold ? AppColors.text : AppColors.muted,
                fontSize: bold ? 15 : 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: bold ? 17 : 14,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: valueColor ?? AppColors.text,
                fontFeatures: tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Garis pemisah selebar layar (pengganti kartu).
class Rule extends StatelessWidget {
  const Rule({super.key, this.indent = 0, this.height = 1});

  final double indent;
  final double height;

  @override
  Widget build(BuildContext context) => Divider(height: height, indent: indent);
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.onAction});

  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: AppColors.ruleStrong),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: text.titleMedium),
              if (message != null) ...[
                const SizedBox(height: 6),
                Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
              ],
              if (action != null) ...[
                const SizedBox(height: 20),
                FilledButton(onPressed: onAction, child: Text(action!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: 'Data belum bisa dimuat',
      message: message,
      action: onRetry == null ? null : 'Coba lagi',
      onAction: onRetry,
    );
  }
}

/// FutureBuilder dengan tampilan loading & error. Bila [initialData] diisi,
/// data itu langsung tampil sambil data terbaru dimuat.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.future, required this.builder, this.onRetry, this.initialData});

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback? onRetry;
  final T? initialData;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      initialData: initialData,
      builder: (context, snapshot) {
        if (snapshot.hasError && !snapshot.hasData) {
          return ErrorView(message: snapshot.error.toString(), onRetry: onRetry);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

/// Tombol utama dengan indikator loading.
class LoadingButton extends StatelessWidget {
  const LoadingButton({super.key, required this.label, required this.loading, required this.onPressed, this.icon});

  final String label;
  final bool loading;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}

/// Bilah tombol di bawah layar (di atas navigasi sistem), dipisah garis tipis.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child, this.leading});

  final Widget child;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.rule))),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 16)],
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol − angka + untuk jumlah barang (target sentuh 48dp).
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 999,
    this.compact = false,
  });

  final int value;
  final int min;
  final int max;
  final bool compact;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 40.0 : 48.0;
    Widget button(IconData icon, String tooltip, VoidCallback? onTap) => SizedBox(
      width: h,
      height: h,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: 18,
        color: AppColors.ink,
        disabledColor: AppColors.ruleStrong,
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );

    return Container(
      height: h,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ruleStrong),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove, 'Kurangi', value > min ? () => onChanged(value - 1) : null),
          Container(
            width: compact ? 32 : 44,
            height: h,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              border: Border.symmetric(vertical: BorderSide(color: AppColors.rule)),
            ),
            child: Text(
              '$value',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, fontFeatures: tabular),
            ),
          ),
          button(Icons.add, 'Tambah', value < max ? () => onChanged(value + 1) : null),
        ],
      ),
    );
  }
}

/// Tag kecil berwarna (Habis, Sisa 3, -20%).
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.color = AppColors.text, this.filled = true});

  final String label;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? color : Colors.white,
        border: filled ? null : Border.all(color: color),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label.toUpperCase(),
        style: formLabel(size: 11, color: filled ? Colors.white : color, weight: FontWeight.w800),
      ),
    );
  }
}
