import '../core/api_client.dart';
import '../models/cart_item.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/paginated.dart';
import '../models/product.dart';

class HomeData {
  HomeData({
    required this.featured,
    required this.latest,
    required this.categories,
    required this.productCount,
    required this.shippingCost,
  });

  final List<Product> featured;
  final List<Product> latest;
  final List<Category> categories;
  final int productCount;
  final double shippingCost;
}

class ProductDetail {
  ProductDetail(this.product, this.related);

  final Product product;
  final List<Product> related;
}

/// Endpoint toko untuk pelanggan: katalog publik & pesanan.
class StoreService {
  StoreService(this._api);

  final ApiClient _api;

  static List<Product> _products(dynamic list) =>
      (list as List).map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();

  Future<HomeData> home() async {
    final json = await _api.get('/home') as Map<String, dynamic>;
    return HomeData(
      featured: _products(json['featured']),
      latest: _products(json['latest']),
      categories: (json['categories'] as List).map((e) => Category.fromJson(e)).toList(),
      productCount: json['product_count'] ?? 0,
      shippingCost: (json['shipping_cost'] as num?)?.toDouble() ?? 15000,
    );
  }

  Future<List<Category>> categories() async {
    final json = await _api.get('/categories') as Map<String, dynamic>;
    return (json['data'] as List).map((e) => Category.fromJson(e)).toList();
  }

  Future<Paginated<Product>> products({int page = 1, String? search, int? categoryId}) async {
    final json = await _api.get('/products', query: {'page': page, 'search': search, 'category': categoryId});
    return Paginated.fromJson(json, Product.fromJson);
  }

  Future<ProductDetail> product(int id) async {
    final json = await _api.get('/products/$id') as Map<String, dynamic>;
    return ProductDetail(Product.fromJson(json['data']), _products(json['related']));
  }

  /// Data produk terbaru saja (dipakai untuk mencocokkan isi keranjang).
  Future<Product> productOnly(int id) async => (await product(id)).product;

  Future<Order> cancelOrder(int id) async {
    final json = await _api.post('/orders/$id/cancel') as Map<String, dynamic>;
    return Order.fromJson(json['data']);
  }

  Future<Paginated<Order>> myOrders({int page = 1}) async {
    final json = await _api.get('/orders', query: {'page': page});
    return Paginated.fromJson(json, Order.fromJson);
  }

  Future<Order> order(int id) async {
    final json = await _api.get('/orders/$id') as Map<String, dynamic>;
    return Order.fromJson(json['data']);
  }

  Future<Order> placeOrder({
    required List<CartItem> items,
    required String shippingAddress,
    required String paymentMethod,
    String? notes,
  }) async {
    final json = await _api.post('/orders', {
      'items': items.map((e) => e.toOrderJson()).toList(),
      'shipping_address': shippingAddress,
      'payment_method': paymentMethod,
      'notes': notes,
    }) as Map<String, dynamic>;
    return Order.fromJson(json['data']);
  }
}
