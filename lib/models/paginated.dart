import 'json.dart';

/// Hasil paginasi Laravel (`data`, `meta.current_page`, `meta.last_page`, `meta.total`).
class Paginated<T> {
  Paginated({required this.items, required this.currentPage, required this.lastPage, required this.total});

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory Paginated.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) fromJson) {
    final meta = (json['meta'] as Map<String, dynamic>?) ?? const {};
    final items = (json['data'] as List).map((e) => fromJson(e as Map<String, dynamic>)).toList();
    return Paginated(
      items: items,
      currentPage: toInt(meta['current_page'] ?? 1),
      lastPage: toInt(meta['last_page'] ?? 1),
      total: toInt(meta['total'] ?? items.length),
    );
  }
}
