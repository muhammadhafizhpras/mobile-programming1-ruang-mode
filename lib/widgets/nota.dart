import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// Satu baris barang pada nota.
class NotaLine {
  const NotaLine({required this.qty, required this.title, required this.amount, this.subtitle});

  final int qty;
  final String title;
  final String? subtitle;
  final double amount;
}

/// Stempel yang dicap di atas nota.
enum NotaStamp {
  paid('LUNAS', AppColors.notaRed),
  cancelled('BATAL', AppColors.muted),
  refunded('DANA KEMBALI', AppColors.ink);

  const NotaStamp(this.label, this.color);

  final String label;
  final Color color;
}

/// Lembar nota rangkap (salinan kuning): kolom BANYAK / BARANG / JUMLAH,
/// nomor seri merah, total bergaris ganda, dan stempel status pembayaran.
class NotaSheet extends StatelessWidget {
  const NotaSheet({
    super.key,
    required this.lines,
    required this.summary,
    required this.total,
    this.serial,
    this.date,
    this.stamp,
    this.animateStamp = false,
    this.title = 'NOTA',
  });

  final String title;
  final String? serial;
  final DateTime? date;
  final List<NotaLine> lines;

  /// Baris ringkasan (Subtotal, Ongkos kirim, Diskon) — label & nilai.
  final List<(String, String)> summary;
  final double total;
  final NotaStamp? stamp;
  final bool animateStamp;

  static const _qtyW = 52.0;
  static const _amountW = 104.0;

  @override
  Widget build(BuildContext context) {
    final sheet = Container(
      decoration: BoxDecoration(
        color: AppColors.copyYellow,
        border: Border.all(color: AppColors.copyRule),
        borderRadius: BorderRadius.circular(2),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(title, style: formLabel(size: 17, color: AppColors.notaRed, weight: FontWeight.w800)),
              const Spacer(),
              if (serial != null)
                Flexible(
                  flex: 6,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'No. ', style: formLabel(size: 12, color: AppColors.notaRed)),
                        TextSpan(
                          text: serial,
                          style: const TextStyle(
                            color: AppColors.notaRed,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            fontFeatures: tabular,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          if (date != null) ...[
            const SizedBox(height: 4),
            Text('Tgl. ${dateTime(date)}', style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
          ],
          const SizedBox(height: 10),
          const _DoubleRule(),
          _row(
            qty: Text('BANYAK', style: formLabel(size: 11, color: AppColors.notaRed), textAlign: TextAlign.center),
            item: Text('BARANG', style: formLabel(size: 11, color: AppColors.notaRed)),
            amount: Text('JUMLAH', style: formLabel(size: 11, color: AppColors.notaRed), textAlign: TextAlign.right),
            vertical: 7,
          ),
          for (final l in lines)
            _row(
              qty: Text(
                '${l.qty}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink, fontFeatures: tabular),
              ),
              item: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.3)),
                  if (l.subtitle != null && l.subtitle!.isNotEmpty)
                    Text(l.subtitle!, style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.3)),
                ],
              ),
              amount: Text(
                number(l.amount),
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink, fontFeatures: tabular),
              ),
            ),
          const SizedBox(height: 8),
          for (final (label, value) in summary) _summaryRow(label, value),
          const SizedBox(height: 6),
          const _DoubleRule(),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: _qtyW),
              Text('TOTAL', style: formLabel(size: 15, color: AppColors.text, weight: FontWeight.w800)),
              const Spacer(),
              Text(
                rupiah(total),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                  fontFeatures: tabular,
                ),
              ),
            ],
          ),
          // Ruang kosong di kaki nota untuk stempel, agar angka tetap terbaca
          if (stamp != null) const SizedBox(height: 62),
        ],
      ),
    );

    if (stamp == null) return sheet;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        sheet,
        Positioned(
          right: 24,
          bottom: 12,
          child: IgnorePointer(child: StampMark(stamp: stamp!, animate: animateStamp)),
        ),
      ],
    );
  }

  static Widget _row({required Widget qty, required Widget item, required Widget amount, double vertical = 9}) {
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.notaRule))),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _qtyW,
              child: Padding(padding: EdgeInsets.symmetric(vertical: vertical), child: qty),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  border: Border.symmetric(vertical: BorderSide(color: AppColors.notaRule)),
                ),
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: vertical),
                child: item,
              ),
            ),
            SizedBox(
              width: _amountW,
              child: Padding(padding: EdgeInsets.fromLTRB(8, vertical, 0, vertical), child: amount),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          const SizedBox(width: _qtyW + 10),
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: tabular)),
        ],
      ),
    );
  }
}

class _DoubleRule extends StatelessWidget {
  const _DoubleRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.notaRed, width: 1.2),
          bottom: BorderSide(color: AppColors.notaRed, width: 1.2),
        ),
      ),
    );
  }
}

/// Stempel karet bergaris ganda yang dicap miring. Bila [animate] = true,
/// stempel "turun" sekali (membesar lalu mengecil ke ukuran asli).
class StampMark extends StatefulWidget {
  const StampMark({super.key, required this.stamp, this.animate = false});

  final NotaStamp stamp;
  final bool animate;

  @override
  State<StampMark> createState() => _StampMarkState();
}

class _StampMarkState extends State<StampMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.animate || reduce) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.stamp.color;
    final mark = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.85), width: 2.4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: 0.85), width: 1),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          widget.stamp.label,
          style: TextStyle(
            fontFamily: condensedFont,
            fontWeight: FontWeight.w800,
            fontSize: 28,
            letterSpacing: 4,
            height: 1.05,
            color: color.withValues(alpha: 0.85),
          ),
        ),
      ),
    );

    return Semantics(
      label: 'Stempel ${widget.stamp.label}',
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) => Opacity(
          opacity: _t.value.clamp(0, 1),
          child: Transform.rotate(
            angle: -0.18,
            child: Transform.scale(scale: 1.45 - 0.45 * _t.value, child: child),
          ),
        ),
        child: mark,
      ),
    );
  }
}

/// Stempel yang sesuai dengan status pesanan.
NotaStamp? stampFor({required String status, required String paymentStatus}) {
  if (status == 'cancelled') return paymentStatus == 'refunded' ? NotaStamp.refunded : NotaStamp.cancelled;
  if (paymentStatus == 'paid') return NotaStamp.paid;
  if (paymentStatus == 'refunded') return NotaStamp.refunded;
  return null;
}
