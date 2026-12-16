import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../models/order.dart';
import 'nota.dart';
import 'status_badge.dart';

/// Baris pesanan bergaya buku besar: nomor & tanggal di kiri, total & status di kanan.
class OrderRow extends StatelessWidget {
  const OrderRow({super.key, required this.order, required this.onTap, this.showCustomer = false});

  final Order order;
  final VoidCallback onTap;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
    final meta = [
      dateTime(order.createdAt),
      if (order.itemsCount != null) '${order.itemsCount} barang',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showCustomer && order.user != null) ...[
                    Text(
                      order.user!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    order.orderNumber,
                    style: TextStyle(
                      fontFamily: condensedFont,
                      fontWeight: FontWeight.w700,
                      fontSize: showCustomer ? 13.5 : 16,
                      letterSpacing: 0.4,
                      color: showCustomer ? AppColors.muted : AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(meta, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${order.paymentMethodLabel} · '),
                        TextSpan(
                          text: order.paymentStatusLabel,
                          style: TextStyle(color: paymentStatusColor(order.paymentStatus), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    style: const TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rupiah(order.total),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, fontFeatures: tabular),
                ),
                const SizedBox(height: 8),
                StatusBadge.order(order.status, order.statusLabel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Progres status: Menunggu → Diproses → Dikirim → Selesai, sebagai bilah bersegmen.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});

  final Order order;

  static const _steps = [
    ('pending', 'Menunggu'),
    ('processing', 'Diproses'),
    ('shipped', 'Dikirim'),
    ('completed', 'Selesai'),
  ];

  @override
  Widget build(BuildContext context) {
    if (order.isCancelled) {
      return Row(
        children: [
          const Icon(Icons.block, color: AppColors.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              order.paymentStatus == 'refunded'
                  ? 'Pesanan dibatalkan. Pembayaran dikembalikan.'
                  : 'Pesanan dibatalkan. Stok barang sudah dikembalikan ke toko.',
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        ],
      );
    }

    final current = _steps.indexWhere((s) => s.$1 == order.status);
    return Semantics(
      label: 'Status pesanan: ${order.statusLabel}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 4,
                    color: i <= current ? AppColors.ink : AppColors.rule,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _steps[i].$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                      color: i <= current ? AppColors.text : AppColors.faint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pita abu-abu pemisah antarbagian.
class SectionGap extends StatelessWidget {
  const SectionGap({super.key});

  @override
  Widget build(BuildContext context) => Container(height: 8, color: AppColors.ground);
}

/// Nota lengkap untuk sebuah pesanan.
NotaSheet notaForOrder(Order order, {bool animateStamp = false}) => NotaSheet(
  serial: order.orderNumber,
  date: order.createdAt,
  lines: [
    for (final i in order.items)
      NotaLine(qty: i.quantity, title: i.productName, subtitle: [
        if (i.variant.isNotEmpty) i.variant,
        '@ ${number(i.price)}',
      ].join(' · '), amount: i.subtotal),
  ],
  summary: [
    ('Subtotal', number(order.subtotal)),
    ('Ongkos kirim', number(order.shippingCost)),
    if (order.discount > 0) ('Diskon', '- ${number(order.discount)}'),
  ],
  total: order.total,
  stamp: stampFor(status: order.status, paymentStatus: order.paymentStatus),
  animateStamp: animateStamp,
);

/// Isi detail pesanan (dipakai di sisi pelanggan & admin).
class OrderDetailBody extends StatelessWidget {
  const OrderDetailBody({super.key, required this.order, this.header, this.footer, this.animateStamp = false});

  final Order order;
  final Widget? header;
  final Widget? footer;
  final bool animateStamp;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ?header,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(order.statusLabel, style: text.titleLarge)),
                  Text(
                    order.paymentStatusLabel,
                    style: TextStyle(fontWeight: FontWeight.w700, color: paymentStatusColor(order.paymentStatus)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OrderTimeline(order: order),
            ],
          ),
        ),
        const SectionGap(),
        Padding(padding: const EdgeInsets.all(16), child: notaForOrder(order, animateStamp: animateStamp)),
        const SectionGap(),
        _PaymentSection(order: order),
        const SectionGap(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ALAMAT PENGIRIMAN', style: formLabel()),
              const SizedBox(height: 6),
              Text(order.shippingAddress?.isNotEmpty == true ? order.shippingAddress! : '-'),
              if (order.notes?.isNotEmpty == true) ...[
                const SizedBox(height: 16),
                Text('CATATAN', style: formLabel()),
                const SizedBox(height: 6),
                Text(order.notes!),
              ],
            ],
          ),
        ),
        if (footer != null) ...[const SectionGap(), footer!],
      ],
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('PEMBAYARAN', style: formLabel()),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(paymentMethodIcon(order.paymentMethod), color: AppColors.ink, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(order.paymentMethodLabel, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              ),
              StatusBadge.payment(order.paymentStatus, order.paymentStatusLabel),
            ],
          ),
          if (order.paymentReference != null) ...[
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.ruleStrong),
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.paymentMethod == 'transfer' ? 'Nomor Virtual Account' : 'ID Transaksi E-Wallet',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                        ),
                        const SizedBox(height: 2),
                        SelectableText(
                          order.paymentReference!,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                            letterSpacing: 0.6,
                            fontFeatures: tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin nomor',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.paymentReference!));
                      showSnack(context, 'Nomor referensi disalin');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Simulasi pembayaran: pembayaran online langsung tercatat lunas.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ] else if (order.paymentMethod == 'cod' && !order.isPaid && !order.isCancelled) ...[
            const SizedBox(height: 10),
            const Text(
              'Siapkan uang pas. Pembayaran dilakukan saat barang diterima.',
              style: TextStyle(color: AppColors.muted, fontSize: 13.5),
            ),
          ],
        ],
      ),
    );
  }
}
