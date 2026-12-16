import 'package:flutter_test/flutter_test.dart';
import 'package:ruang_mode_mobile/core/api_client.dart';
import 'package:ruang_mode_mobile/models/product.dart';
import 'package:ruang_mode_mobile/providers/cart_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product _product({int id = 1, int stock = 5, double price = 100000, double? sale, bool active = true}) =>
    Product.fromJson({
  'id': id,
  'category_id': 1,
  'name': 'Kaos $id',
  'sku': 'SKU-$id',
  'price': price,
  'sale_price': sale,
  'effective_price': sale ?? price,
  'is_on_sale': sale != null,
  'stock': stock,
  'sizes': ['S', 'M'],
  'colors': ['Hitam'],
  'is_active': active,
});

void main() {
  late CartProvider cart;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cart = CartProvider(await SharedPreferences.getInstance());
  });

  test('varian berbeda menjadi item terpisah, varian sama digabung', () {
    final p = _product();
    cart.add(p, quantity: 1, size: 'S', color: 'Hitam');
    cart.add(p, quantity: 1, size: 'M', color: 'Hitam');
    cart.add(p, quantity: 2, size: 'S', color: 'Hitam');

    expect(cart.items.length, 2);
    expect(cart.items.firstWhere((e) => e.size == 'S').quantity, 3);
    expect(cart.totalQuantity, 4);
  });

  test('tidak bisa melebihi stok (dihitung lintas varian)', () {
    final p = _product(stock: 3);
    expect(cart.add(p, quantity: 2, size: 'S'), isTrue);
    expect(cart.add(p, quantity: 2, size: 'M'), isFalse);
    expect(cart.add(p, quantity: 1, size: 'M'), isTrue);

    final m = cart.items.firstWhere((e) => e.size == 'M');
    expect(cart.canIncrease(m), isFalse);
    cart.setQuantity(m.key, 10);
    expect(m.quantity, 1, reason: 'dibatasi sisa stok setelah varian lain');
  });

  test('subtotal memakai harga diskon, total + ongkir Rp15.000', () {
    cart.add(_product(price: 285000, sale: 228000), quantity: 2);
    expect(cart.subtotal, 456000);
    expect(cart.total, 456000 + 15000);
  });

  test('keranjang tersimpan dan dimuat ulang dari perangkat', () async {
    cart.add(_product(), quantity: 2, size: 'M');
    final reloaded = CartProvider(await SharedPreferences.getInstance());
    expect(reloaded.totalQuantity, 2);
    expect(reloaded.items.single.key, '1|M|');
  });

  test('keranjang kosong tidak dikenai ongkir', () {
    expect(cart.total, 0);
  });

  test('sinkronisasi: harga terbaru, jumlah dipangkas, produk nonaktif dihapus', () async {
    cart.add(_product(id: 1, stock: 5), quantity: 3, size: 'S');
    cart.add(_product(id: 1, stock: 5), quantity: 2, size: 'M');
    cart.add(_product(id: 2), quantity: 1);
    cart.add(_product(id: 3), quantity: 1);

    final server = {
      1: _product(id: 1, stock: 4, price: 90000), // stok turun & harga berubah
      2: _product(id: 2, active: false), // dinonaktifkan admin
    };
    final result = await cart.sync((id) async {
      final p = server[id];
      if (p == null) throw ApiException('Data tidak ditemukan.', statusCode: 404);
      return p;
    });

    expect(result.changed, isTrue);
    expect(cart.items.map((e) => e.productId).toSet(), {1});
    expect(cart.quantityOf(1), 4, reason: 'total varian dipangkas ke stok terbaru');
    expect(cart.items.every((e) => e.price == 90000), isTrue);
    expect(cart.remainingFor(server[1]!), 0);
  });
}
