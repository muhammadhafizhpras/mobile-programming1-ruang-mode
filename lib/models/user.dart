import 'json.dart';

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.address,
    this.ordersCount,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? address;
  final int? ordersCount;

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: toInt(json['id']),
    name: json['name'] ?? '',
    email: json['email'] ?? '',
    role: json['role'] ?? 'customer',
    phone: toStr(json['phone']),
    address: toStr(json['address']),
    ordersCount: json['orders_count'] == null ? null : toInt(json['orders_count']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'phone': phone,
    'address': address,
  };
}
