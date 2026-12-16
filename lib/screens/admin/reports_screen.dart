import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/json.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/order_view.dart';
import 'admin_orders_screen.dart';

/// Laporan penjualan per periode + ekspor Excel (.xlsx).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _period = 'monthly';
  late Future<ReportData> _future = context.read<AdminService>().report(_period);
  bool _exporting = false;

  static const _periods = {'today': 'Hari ini', 'monthly': 'Bulan ini', 'yearly': 'Tahun ini'};

  Future<void> _load() async {
    final f = context.read<AdminService>().report(_period);
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final bytes = await context.read<AdminService>().exportExcel(_period);
      final name = 'Laporan_Penjualan_${_period}_${DateTime.now().toIso8601String().substring(0, 10)}.xlsx';
      const mime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

      final XFile file;
      if (kIsWeb) {
        file = XFile.fromData(bytes, name: name, mimeType: mime);
      } else {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/$name';
        await File(path).writeAsBytes(bytes);
        file = XFile(path, mimeType: mime, name: name);
      }
      await SharePlus.instance.share(ShareParams(files: [file], fileNameOverrides: [name], subject: name));
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal mengekspor laporan: $e', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan penjualan'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: _exporting ? null : _export,
              icon: _exporting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.file_download_outlined),
              label: const Text('Excel'),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [for (final e in _periods.entries) ButtonSegment(value: e.key, label: Text(e.value))],
                selected: {_period},
                onSelectionChanged: (s) {
                  _period = s.first;
                  _load();
                },
              ),
            ),
          ),
        ),
      ),
      body: AsyncView<ReportData>(
        future: _future,
        onRetry: _load,
        builder: (context, r) {
          final maxCat = r.topCategories.map((e) => toInt(e['total_qty'])).fold(1, (a, b) => a > b ? a : b);
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    decoration: BoxDecoration(
                      color: AppColors.copyYellow,
                      border: Border.all(color: AppColors.copyRule),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REKAP PENJUALAN · ${_periods[_period]!.toUpperCase()}',
                          style: formLabel(size: 12.5, color: AppColors.notaRed, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            rupiah(r.totalRevenue),
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, fontFeatures: tabular),
                          ),
                        ),
                        const Text('pendapatan dari pesanan lunas', style: TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 10),
                        Container(
                          height: 4,
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: AppColors.notaRed, width: 1.2),
                              bottom: BorderSide(color: AppColors.notaRed, width: 1.2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        InfoRow('Pesanan lunas', number(r.totalOrders)),
                        InfoRow('Rata-rata per pesanan', rupiah(r.avgOrderValue)),
                      ],
                    ),
                  ),
                ),
                SectionHeader('Produk terlaris', padding: const EdgeInsets.fromLTRB(16, 8, 16, 8)),
                const Divider(),
                if (r.topProducts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada penjualan lunas pada periode ini.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (var i = 0; i < r.topProducts.length; i++) ...[
                  _RankRow(
                    rank: i + 1,
                    title: '${r.topProducts[i]['product_name']}',
                    subtitle: '${toInt(r.topProducts[i]['total_qty'])} terjual',
                    value: rupiah(toDouble(r.topProducts[i]['total_revenue'])),
                  ),
                  const Divider(indent: 52),
                ],
                const SectionHeader('Penjualan per kategori'),
                const Divider(),
                if (r.topCategories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada data.', style: TextStyle(color: AppColors.muted)),
                  ),
                const SizedBox(height: 6),
                for (final c in r.topCategories)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w600))),
                            Text(
                              '${toInt(c['total_qty'])} pcs · ${rupiah(toDouble(c['total_revenue']))}',
                              style: const TextStyle(color: AppColors.muted, fontFeatures: tabular),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: toInt(c['total_qty']) / maxCat,
                          minHeight: 6,
                          color: AppColors.ink,
                          backgroundColor: AppColors.rule,
                        ),
                      ],
                    ),
                  ),
                SectionHeader('Pesanan lunas', trailing: '${r.recentOrders.length} terbaru'),
                const Divider(),
                if (r.recentOrders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Tidak ada pesanan lunas.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final o in r.recentOrders) ...[
                  OrderRow(
                    order: o,
                    showCustomer: true,
                    onTap: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => AdminOrderDetailScreen(orderId: o.id))),
                  ),
                  const Divider(indent: 16),
                ],
                const SectionHeader('Stok menipis'),
                const Divider(),
                if (r.lowStock.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Semua stok di atas 10.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final p in r.lowStock) ...[
                  ListTile(
                    leading: SizedBox(width: 40, height: 50, child: AppImage(p.image, radius: 2)),
                    title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(p.category?.name ?? ''),
                    trailing: Text(
                      '${p.stock}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        fontFeatures: tabular,
                        color: p.stock <= 5 ? AppColors.danger : AppColors.warning,
                      ),
                    ),
                  ),
                  const Divider(indent: 72),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.rank, required this.title, required this.subtitle, required this.value});

  final int rank;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$rank',
              style: TextStyle(
                fontFamily: condensedFont,
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: rank == 1 ? AppColors.notaRed : AppColors.faint,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
        ],
      ),
    );
  }
}
