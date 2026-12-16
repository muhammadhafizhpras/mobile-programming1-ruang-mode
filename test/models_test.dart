import 'package:flutter_test/flutter_test.dart';
import 'package:ruang_mode_mobile/core/api_client.dart';
import 'package:ruang_mode_mobile/core/format.dart';
import 'package:ruang_mode_mobile/models/order.dart';
import 'package:ruang_mode_mobile/models/paginated.dart';
import 'package:ruang_mode_mobile/models/product.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('parse produk dari API', () {
    final p = Product.fromJson({
      'id': 1,
      'category_id': 2,
      'category': {'id': 2, 'name': 'Baju Wanita', 'is_active': true},
      'name': 'Blouse Floral Premium',
      'sku': 'BW-001',
      'price': 285000,
      'sale_price': 228000,
      'effective_price': 228000,
      'is_on_sale': true,
      'stock': 4,
      'sizes': ['S', 'M', 'L'],
      'colors': ['Floral Pink'],
      'is_active': true,
      'is_featured': true,
    });
    expect(p.category!.name, 'Baju Wanita');
    expect(p.discountPercent, 20);
    expect(p.isLowStock, isTrue);
    expect(p.sizes, ['S', 'M', 'L']);
  });

  test('parse pesanan + paginasi', () {
    final page = Paginated.fromJson({
      'data': [
        {
          'id': 9,
          'order_number': 'ORD-1',
          'subtotal': 456000,
          'shipping_cost': 15000,
          'discount': 0,
          'total': 471000,
          'status': 'processing',
          'status_label': 'Diproses',
          'payment_method': 'e-wallet',
          'payment_method_label': 'E-Wallet',
          'payment_status': 'paid',
          'payment_status_label': 'Sudah Bayar',
          'payment_reference': 'TRX-20261107-ABCDEF12',
          'items': [
            {
              'id': 1,
              'product_id': 1,
              'product_name': 'Blouse',
              'price': 228000,
              'quantity': 2,
              'subtotal': 456000,
              'size': 'M',
              'color': null,
            },
          ],
          'created_at': '2026-11-07T15:54:59+00:00',
        },
      ],
      'meta': {'current_page': 1, 'last_page': 2, 'total': 11},
    }, Order.fromJson);

    expect(page.hasMore, isTrue);
    final o = page.items.single;
    expect(o.isOnlinePayment, isTrue);
    expect(o.items.single.variant, 'M');
    expect(o.createdAt, isNotNull);
  });

  test('format rupiah', () {
    expect(rupiah(285000), 'Rp 285.000');
  });

  test('alamat server dinormalisasi', () async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(await SharedPreferences.getInstance());
    await api.setBaseUrl('192.168.1.5:8000/api/');
    expect(api.baseUrl, 'http://192.168.1.5:8000');
  });
}
