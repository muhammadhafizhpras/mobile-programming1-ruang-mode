import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/category.dart';
import '../models/json.dart';
import '../models/order.dart';
import '../models/paginated.dart';
import '../models/product.dart';
import '../models/user.dart';

class DashboardData {
  DashboardData(this.json);

  final Map<String, dynamic> json;

  Map<String, dynamic> get stats => json['stats'] as Map<String, dynamic>;
  List<Order> get recentOrders => (json['recent_orders'] as List).map((e) => Order.fromJson(e)).toList();
  List<Map<String, dynamic>> get topCategories => (json['top_categories'] as List).cast<Map<String, dynamic>>();
  List<Product> get lowStock => (json['low_stock_products'] as List).map((e) => Product.fromJson(e)).toList();
}

class ReportData {
  ReportData(this.json);

  final Map<String, dynamic> json;

  double get totalRevenue => toDouble(json['total_revenue']);
  int get totalOrders => toInt(json['total_orders']);
  double get avgOrderValue => toDouble(json['avg_order_value']);
  List<Map<String, dynamic>> get topProducts => (json['top_products'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get topCategories => (json['top_categories'] as List).cast<Map<String, dynamic>>();
  List<Order> get recentOrders => (json['recent_orders'] as List).map((e) => Order.fromJson(e)).toList();
  List<Product> get lowStock => (json['low_stock_products'] as List).map((e) => Product.fromJson(e)).toList();
}

class ProductOrderLine {
  ProductOrderLine(this.json);

  final Map<String, dynamic> json;

  int get orderId => toInt(json['order_id']);
  String get orderNumber => json['order_number'] ?? '-';
  String get status => json['order_status'] ?? '';
  String get statusLabel => json['order_status_label'] ?? '';
  int get quantity => toInt(json['quantity']);
  double get subtotal => toDouble(json['subtotal']);
  String get variant => [json['size'], json['color']].where((e) => e != null && '$e'.isNotEmpty).join(' · ');
}

/// Endpoint panel admin (`/api/admin/...`).
class AdminService {
  AdminService(this._api);

  final ApiClient _api;

  Future<DashboardData> dashboard() async => DashboardData(await _api.get('/admin/dashboard'));

  // ---------- Kategori ----------
  Future<Paginated<Category>> categories({int page = 1, String? search}) async => Paginated.fromJson(
    await _api.get('/admin/categories', query: {'page': page, 'search': search}),
    Category.fromJson,
  );

  Future<List<Category>> allCategories() async {
    final json = await _api.get('/admin/categories', query: {'all': 1});
    return (json['data'] as List).map((e) => Category.fromJson(e)).toList();
  }

  Future<String> saveCategory({int? id, required Map<String, String> fields, UploadFile? image}) async {
    final json = await _api.multipart(
      id == null ? '/admin/categories' : '/admin/categories/$id',
      fields: fields,
      file: image,
      method: id == null ? 'POST' : 'PUT',
    );
    return json['message'] ?? 'Tersimpan';
  }

  Future<String> deleteCategory(int id) async => (await _api.delete('/admin/categories/$id'))['message'];

  // ---------- Produk ----------
  Future<Paginated<Product>> products({int page = 1, String? search, int? categoryId, String? status}) async =>
      Paginated.fromJson(
        await _api.get(
          '/admin/products',
          query: {'page': page, 'search': search, 'category': categoryId, 'status': status},
        ),
        Product.fromJson,
      );

  Future<List<Product>> productsInStock() async {
    final json = await _api.get('/admin/products', query: {'all': 1, 'in_stock': 1});
    return (json['data'] as List).map((e) => Product.fromJson(e)).toList();
  }

  Future<(Product, List<ProductOrderLine>)> product(int id) async {
    final json = await _api.get('/admin/products/$id') as Map<String, dynamic>;
    return (
      Product.fromJson(json['data']),
      (json['order_items'] as List).map((e) => ProductOrderLine(e as Map<String, dynamic>)).toList(),
    );
  }

  Future<String> saveProduct({int? id, required Map<String, String> fields, UploadFile? image}) async {
    final json = await _api.multipart(
      id == null ? '/admin/products' : '/admin/products/$id',
      fields: fields,
      file: image,
      method: id == null ? 'POST' : 'PUT',
    );
    return json['message'] ?? 'Tersimpan';
  }

  Future<String> deleteProduct(int id) async => (await _api.delete('/admin/products/$id'))['message'];

  // ---------- Pelanggan ----------
  Future<Paginated<AppUser>> customers({int page = 1, String? search}) async =>
      Paginated.fromJson(await _api.get('/admin/customers', query: {'page': page, 'search': search}), AppUser.fromJson);

  Future<List<AppUser>> allCustomers() async {
    final json = await _api.get('/admin/customers', query: {'all': 1});
    return (json['data'] as List).map((e) => AppUser.fromJson(e)).toList();
  }

  Future<String> saveCustomer({int? id, required Map<String, dynamic> data}) async {
    final json = id == null ? await _api.post('/admin/customers', data) : await _api.put('/admin/customers/$id', data);
    return json['message'] ?? 'Tersimpan';
  }

  Future<String> deleteCustomer(int id) async => (await _api.delete('/admin/customers/$id'))['message'];

  // ---------- Pesanan ----------
  Future<Paginated<Order>> orders({int page = 1, String? search, String? status, String? paymentStatus}) async =>
      Paginated.fromJson(
        await _api.get(
          '/admin/orders',
          query: {'page': page, 'search': search, 'status': status, 'payment_status': paymentStatus},
        ),
        Order.fromJson,
      );

  Future<Order> order(int id) async => Order.fromJson((await _api.get('/admin/orders/$id'))['data']);

  Future<Order> createOrder(Map<String, dynamic> data) async =>
      Order.fromJson((await _api.post('/admin/orders', data))['data']);

  Future<Order> updateOrderStatus(int id, String status) async =>
      Order.fromJson((await _api.patch('/admin/orders/$id/status', {'status': status}))['data']);

  Future<Order> updatePaymentStatus(int id, String paymentStatus) async =>
      Order.fromJson((await _api.patch('/admin/orders/$id/payment', {'payment_status': paymentStatus}))['data']);

  Future<String> deleteOrder(int id) async => (await _api.delete('/admin/orders/$id'))['message'];

  // ---------- Laporan ----------
  Future<ReportData> report(String period) async =>
      ReportData(await _api.get('/admin/reports', query: {'period': period}));

  Future<Uint8List> exportExcel(String period) =>
      _api.download('/admin/reports/export-excel', query: {'period': period});
}
