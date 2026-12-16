import 'json.dart';

class Category {
  Category({
    required this.id,
    required this.name,
    this.description,
    this.image,
    this.isActive = true,
    this.productsCount,
  });

  final int id;
  final String name;
  final String? description;
  final String? image;
  final bool isActive;
  final int? productsCount;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: toInt(json['id']),
    name: json['name'] ?? '',
    description: toStr(json['description']),
    image: toStr(json['image']),
    isActive: json['is_active'] == true,
    productsCount: json['products_count'] == null ? null : toInt(json['products_count']),
  );
}
