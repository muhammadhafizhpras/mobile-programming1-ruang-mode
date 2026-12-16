import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Label status bergaris, seperti cap kecil di buku nota.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  factory StatusBadge.order(String status, String label) => StatusBadge(label: label, color: orderStatusColor(status));

  factory StatusBadge.payment(String status, String label) =>
      StatusBadge(label: label, color: paymentStatusColor(status));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        border: Border.all(color: color.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(label.toUpperCase(), style: formLabel(size: 11.5, color: color, weight: FontWeight.w800)),
    );
  }
}

const _teal = Color(0xFF00676D);

Color orderStatusColor(String status) => switch (status) {
  'pending' => AppColors.warning,
  'processing' => AppColors.ink,
  'shipped' => _teal,
  'completed' => AppColors.success,
  'cancelled' => AppColors.muted,
  _ => AppColors.muted,
};

Color paymentStatusColor(String status) => switch (status) {
  'paid' => AppColors.success,
  'refunded' => AppColors.ink,
  _ => AppColors.notaRed,
};

IconData paymentMethodIcon(String method) => switch (method) {
  'transfer' => Icons.account_balance_outlined,
  'e-wallet' => Icons.account_balance_wallet_outlined,
  _ => Icons.payments_outlined,
};
