import 'json.dart';
import 'product.dart';

/// Item keranjang. Key `productId|size|color` sama seperti keranjang session di web,
/// sehingga varian berbeda dari produk yang sama menjadi item terpisah.
class CartItem {
  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    required this.stock,
    this.image,
    this.size = '',
    this.color = '',
  });

  final int productId;
  final String name;
  final double price;
  final String? image;
  final String size;
  final String color;
  int quantity;
  int stock;

  String get key => '$productId|$size|$color';
  double get subtotal => price * quantity;
  String get variant => [size, color].where((e) => e.isNotEmpty).join(' · ');

  factory CartItem.fromProduct(Product product, {required int quantity, String size = '', String color = ''}) =>
      CartItem(
        productId: product.id,
        name: product.name,
        price: product.effectivePrice,
        image: product.image,
        quantity: quantity,
        stock: product.stock,
        size: size,
        color: color,
      );

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: toInt(json['product_id']),
    name: json['name'] ?? '',
    price: toDouble(json['price']),
    image: toStr(json['image']),
    quantity: toInt(json['quantity']),
    stock: toInt(json['stock']),
    size: json['size'] ?? '',
    color: json['color'] ?? '',
  );

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'name': name,
    'price': price,
    'image': image,
    'quantity': quantity,
    'stock': stock,
    'size': size,
    'color': color,
  };

  /// Format item untuk endpoint checkout `POST /api/orders`.
  Map<String, dynamic> toOrderJson() => {'product_id': productId, 'quantity': quantity, 'size': size, 'color': color};
}
