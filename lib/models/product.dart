import 'category.dart';
import 'json.dart';

class Product {
  Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.sku,
    required this.price,
    required this.effectivePrice,
    required this.stock,
    this.category,
    this.description,
    this.salePrice,
    this.isOnSale = false,
    this.size,
    this.color,
    this.sizes = const [],
    this.colors = const [],
    this.material,
    this.image,
    this.isActive = true,
    this.isFeatured = false,
  });

  final int id;
  final int categoryId;
  final Category? category;
  final String name;
  final String sku;
  final String? description;
  final double price;
  final double? salePrice;
  final double effectivePrice;
  final bool isOnSale;
  final int stock;
  final String? size;
  final String? color;
  final List<String> sizes;
  final List<String> colors;
  final String? material;
  final String? image;
  final bool isActive;
  final bool isFeatured;

  bool get isLowStock => stock <= 10;
  bool get isOutOfStock => stock <= 0;

  int get discountPercent => isOnSale && price > 0 ? (((price - effectivePrice) / price) * 100).round() : 0;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: toInt(json['id']),
    categoryId: toInt(json['category_id']),
    category: json['category'] is Map<String, dynamic> ? Category.fromJson(json['category']) : null,
    name: json['name'] ?? '',
    sku: json['sku'] ?? '',
    description: toStr(json['description']),
    price: toDouble(json['price']),
    salePrice: json['sale_price'] == null ? null : toDouble(json['sale_price']),
    effectivePrice: toDouble(json['effective_price'] ?? json['price']),
    isOnSale: json['is_on_sale'] == true,
    stock: toInt(json['stock']),
    size: toStr(json['size']),
    color: toStr(json['color']),
    sizes: toStrList(json['sizes']),
    colors: toStrList(json['colors']),
    material: toStr(json['material']),
    image: toStr(json['image']),
    isActive: json['is_active'] == true,
    isFeatured: json['is_featured'] == true,
  );
}
