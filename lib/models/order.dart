import '../core/format.dart';
import 'json.dart';
import 'user.dart';

class OrderItem {
  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
    this.productImage,
    this.size,
    this.color,
  });

  final int id;
  final int productId;
  final String productName;
  final String? productImage;
  final double price;
  final int quantity;
  final double subtotal;
  final String? size;
  final String? color;

  String get variant => [size, color].where((e) => e != null && e.isNotEmpty).join(' · ');

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    id: toInt(json['id']),
    productId: toInt(json['product_id']),
    productName: json['product_name'] ?? '',
    productImage: toStr(json['product_image']),
    price: toDouble(json['price']),
    quantity: toInt(json['quantity']),
    subtotal: toDouble(json['subtotal']),
    size: toStr(json['size']),
    color: toStr(json['color']),
  );
}

class Order {
  Order({
    required this.id,
    required this.orderNumber,
    required this.subtotal,
    required this.shippingCost,
    required this.discount,
    required this.total,
    required this.status,
    required this.statusLabel,
    required this.paymentMethod,
    required this.paymentMethodLabel,
    required this.paymentStatus,
    required this.paymentStatusLabel,
    this.user,
    this.paymentReference,
    this.shippingAddress,
    this.notes,
    this.itemsCount,
    this.items = const [],
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String orderNumber;
  final AppUser? user;
  final double subtotal;
  final double shippingCost;
  final double discount;
  final double total;
  final String status;
  final String statusLabel;
  final String paymentMethod;
  final String paymentMethodLabel;
  final String paymentStatus;
  final String paymentStatusLabel;
  final String? paymentReference;
  final String? shippingAddress;
  final String? notes;
  final int? itemsCount;
  final List<OrderItem> items;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isOnlinePayment => paymentMethod == 'transfer' || paymentMethod == 'e-wallet';
  bool get isPaid => paymentStatus == 'paid';
  bool get isCancelled => status == 'cancelled';

  /// Pelanggan hanya bisa membatalkan pesanan yang belum diproses toko.
  bool get canCancel => status == 'pending';

  int get totalQuantity => itemsCount ?? items.fold<int>(0, (s, e) => s + e.quantity);

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: toInt(json['id']),
    orderNumber: json['order_number'] ?? '',
    user: json['user'] is Map<String, dynamic> ? AppUser.fromJson(json['user']) : null,
    subtotal: toDouble(json['subtotal']),
    shippingCost: toDouble(json['shipping_cost']),
    discount: toDouble(json['discount']),
    total: toDouble(json['total']),
    status: json['status'] ?? 'pending',
    statusLabel: json['status_label'] ?? '',
    paymentMethod: json['payment_method'] ?? '',
    paymentMethodLabel: json['payment_method_label'] ?? '',
    paymentStatus: json['payment_status'] ?? 'unpaid',
    paymentStatusLabel: json['payment_status_label'] ?? '',
    paymentReference: toStr(json['payment_reference']),
    shippingAddress: toStr(json['shipping_address']),
    notes: toStr(json['notes']),
    itemsCount: json['items_count'] == null ? null : toInt(json['items_count']),
    items: json['items'] is List
        ? (json['items'] as List).map((e) => OrderItem.fromJson(e as Map<String, dynamic>)).toList()
        : const [],
    createdAt: parseDate(json['created_at']),
    updatedAt: parseDate(json['updated_at']),
  );
}

/// Label status sama dengan accessor model Order di Laravel.
const orderStatusLabels = {
  'pending': 'Menunggu',
  'processing': 'Diproses',
  'shipped': 'Dikirim',
  'completed': 'Selesai',
  'cancelled': 'Dibatalkan',
};

const paymentStatusLabels = {'unpaid': 'Belum Bayar', 'paid': 'Sudah Bayar', 'refunded': 'Dikembalikan'};

const paymentMethodLabels = {'transfer': 'Transfer Bank', 'e-wallet': 'E-Wallet', 'cod': 'COD'};
