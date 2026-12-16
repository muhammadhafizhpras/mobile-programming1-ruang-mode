import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/theme.dart';
import '../models/product.dart';
import 'app_image.dart';
import 'common.dart';

/// Kartu produk: foto 4:5 tanpa bingkai, nama & harga di bawahnya.
/// Warna di layar katalog hanya datang dari foto produk.
class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Semantics(
      button: true,
      label: '${p.name}, ${p.isOutOfStock ? 'stok habis' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(p.image, radius: 2),
                  if (p.isOutOfStock) Container(color: Colors.white.withValues(alpha: 0.45)),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.isOnSale) Tag('-${p.discountPercent}%', color: AppColors.notaRed),
                        if (p.isOutOfStock) ...[
                          if (p.isOnSale) const SizedBox(height: 4),
                          const Tag('Habis', color: AppColors.text),
                        ] else if (p.stock <= 5) ...[
                          if (p.isOnSale) const SizedBox(height: 4),
                          Tag('Sisa ${p.stock}', color: AppColors.warning, filled: false),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, height: 1.3),
                    ),
                    const SizedBox(height: 4),
                    PriceText(
                      price: p.effectivePrice,
                      originalPrice: p.isOnSale ? p.price : null,
                      size: 14.5,
                      singleLine: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grid produk 2 kolom (3–4 di layar lebar). Tinggi petak = foto 4:5 +
/// area teks yang ikut membesar sesuai ukuran huruf sistem.
class ProductGridDelegate extends SliverGridDelegate {
  const ProductGridDelegate({this.textScale = 1});

  final double textScale;
  static const gap = 12.0;
  static const rowGap = 20.0;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final w = constraints.crossAxisExtent;
    final count = w >= 900 ? 4 : (w >= 560 ? 3 : 2);
    final tileW = (w - gap * (count - 1)) / count;
    final tileH = tileW * 1.25 + 86 * textScale;
    return SliverGridRegularTileLayout(
      crossAxisCount: count,
      mainAxisStride: tileH + rowGap,
      crossAxisStride: tileW + gap,
      childMainAxisExtent: tileH,
      childCrossAxisExtent: tileW,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(ProductGridDelegate oldDelegate) => oldDelegate.textScale != textScale;
}

ProductGridDelegate productGridDelegateOf(BuildContext context) =>
    ProductGridDelegate(textScale: MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0));
