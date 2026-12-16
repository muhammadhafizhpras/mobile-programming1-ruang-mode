import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Hasil pencocokan keranjang dengan data terbaru di server.
class CartSyncResult {
  const CartSyncResult(this.changes);

  /// Kalimat yang menjelaskan setiap perubahan (harga naik, stok berkurang, dll).
  final List<String> changes;

  bool get changed => changes.isNotEmpty;
}

/// Keranjang belanja disimpan di perangkat (pengganti keranjang session di web).
/// Boleh diisi tanpa login; akun baru diminta saat checkout.
/// Dikosongkan setelah checkout berhasil atau saat logout.
class CartProvider extends ChangeNotifier {
  CartProvider(this._prefs) {
    _load();
  }

  static const _kCart = 'cart_items';
  static const shippingCost = 15000.0;

  final SharedPreferences _prefs;
  final Map<String, CartItem> _items = {};
  bool _syncing = false;

  List<CartItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;
  bool get syncing => _syncing;
  int get totalQuantity => _items.values.fold(0, (sum, item) => sum + item.quantity);
  double get subtotal => _items.values.fold(0.0, (sum, item) => sum + item.subtotal);
  double get total => isEmpty ? 0 : subtotal + shippingCost;

  /// Jumlah unit produk tertentu yang sudah ada di keranjang (semua varian).
  int quantityOf(int productId) =>
      _items.values.where((e) => e.productId == productId).fold(0, (sum, e) => sum + e.quantity);

  /// Sisa stok yang masih bisa ditambahkan untuk produk ini.
  int remainingFor(Product product) => (product.stock - quantityOf(product.id)).clamp(0, product.stock);

  /// Tambah produk. Mengembalikan false bila melebihi stok.
  bool add(Product product, {int quantity = 1, String size = '', String color = ''}) {
    if (quantity < 1 || quantityOf(product.id) + quantity > product.stock) return false;

    final item = CartItem.fromProduct(product, quantity: quantity, size: size, color: color);
    final existing = _items[item.key];
    if (existing != null) {
      existing.quantity += quantity;
    }
    // Perbarui harga & stok semua varian produk ini dengan data terbaru
    for (final e in _items.values.where((e) => e.productId == product.id)) {
      e.stock = product.stock;
    }
    if (existing == null) _items[item.key] = item;
    _save();
    return true;
  }

  /// Ubah jumlah item (minimal 1, maksimal sisa stok produk).
  void setQuantity(String key, int quantity) {
    final item = _items[key];
    if (item == null) return;
    final otherVariants = quantityOf(item.productId) - item.quantity;
    final max = (item.stock - otherVariants).clamp(1, 1 << 30);
    item.quantity = quantity.clamp(1, max);
    _save();
  }

  bool canIncrease(CartItem item) => quantityOf(item.productId) < item.stock;

  void remove(String key) {
    _items.remove(key);
    _save();
  }

  /// Kembalikan item yang baru dihapus (tombol "Urungkan").
  void restore(CartItem item) {
    _items[item.key] = item;
    _save();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    _save();
  }

  /// Cocokkan isi keranjang dengan server: nama, harga, gambar & stok terbaru.
  /// Produk yang sudah tidak dijual dihapus; jumlah dipangkas bila stok kurang.
  Future<CartSyncResult> sync(Future<Product> Function(int id) fetchProduct) async {
    if (_items.isEmpty || _syncing) return const CartSyncResult([]);
    _syncing = true;
    notifyListeners();

    final changes = <String>[];
    try {
      final ids = _items.values.map((e) => e.productId).toSet();
      final fresh = <int, Product?>{};
      for (final id in ids) {
        try {
          fresh[id] = await fetchProduct(id);
        } on ApiException catch (e) {
          if (e.statusCode == 404) {
            fresh[id] = null; // dihapus / dinonaktifkan admin
          } else {
            rethrow;
          }
        }
      }

      for (final id in ids) {
        final product = fresh[id];
        final variants = _items.values.where((e) => e.productId == id).toList();
        if (product == null || !product.isActive || product.isOutOfStock) {
          for (final v in variants) {
            _items.remove(v.key);
          }
          changes.add('${variants.first.name} sudah tidak tersedia dan dihapus dari keranjang.');
          continue;
        }

        var priceChanged = false;
        var remaining = product.stock;
        var trimmed = false;
        for (final v in variants) {
          if (v.price != product.effectivePrice) priceChanged = true;
          final qty = v.quantity.clamp(0, remaining);
          if (qty < v.quantity) trimmed = true;
          remaining -= qty;
          final updated = CartItem(
            productId: id,
            name: product.name,
            price: product.effectivePrice,
            image: product.image,
            quantity: qty,
            stock: product.stock,
            size: v.size,
            color: v.color,
          );
          if (qty == 0) {
            _items.remove(v.key);
          } else {
            _items[v.key] = updated;
          }
        }
        if (priceChanged) changes.add('Harga ${product.name} berubah menjadi harga terbaru.');
        if (trimmed) changes.add('Jumlah ${product.name} disesuaikan dengan sisa stok (${product.stock}).');
      }
      _persist();
    } finally {
      _syncing = false;
      notifyListeners();
    }
    return CartSyncResult(changes);
  }

  void _load() {
    final raw = _prefs.getString(_kCart);
    if (raw == null) return;
    try {
      for (final e in jsonDecode(raw) as List) {
        final item = CartItem.fromJson(e as Map<String, dynamic>);
        if (item.quantity > 0) _items[item.key] = item;
      }
    } catch (_) {
      _prefs.remove(_kCart);
    }
  }

  void _persist() => _prefs.setString(_kCart, jsonEncode(_items.values.map((e) => e.toJson()).toList()));

  void _save() {
    _persist();
    notifyListeners();
  }
}
