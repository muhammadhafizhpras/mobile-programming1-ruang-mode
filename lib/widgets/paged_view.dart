import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/paginated.dart';
import 'common.dart';

/// Daftar dengan paginasi otomatis (infinite scroll) + tarik untuk memuat ulang.
/// Ganti `key` widget ini untuk memuat ulang dari halaman 1 (mis. saat filter berubah).
class PagedView<T> extends StatefulWidget {
  const PagedView({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    this.gridDelegate,
    this.header,
    this.padding = EdgeInsets.zero,
    this.divided = true,
    this.empty,
    this.countLabel,
  });

  final Future<Paginated<T>> Function(int page) fetch;
  final Widget Function(BuildContext context, T item, VoidCallback reload) itemBuilder;
  final SliverGridDelegate? gridDelegate;
  final Widget? header;
  final EdgeInsets padding;

  /// Daftar dipisah garis tipis (gaya buku besar) — diabaikan untuk grid.
  final bool divided;
  final Widget? empty;

  /// Teks jumlah hasil, mis. (total) => '24 produk'.
  final String Function(int total)? countLabel;

  @override
  State<PagedView<T>> createState() => PagedViewState<T>();
}

class PagedViewState<T> extends State<PagedView<T>> {
  final _items = <T>[];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  int _total = 0;

  /// Naik setiap refresh agar hasil permintaan lama diabaikan.
  int _generation = 0;

  int get total => _total;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> refresh() async {
    _generation++;
    setState(() {
      _items.clear();
      _page = 0;
      _hasMore = true;
      _error = null;
      _loading = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.fetch(_page + 1);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _page = result.currentPage;
        _hasMore = result.hasMore;
        _total = result.total;
      });
    } catch (e) {
      if (mounted && generation == _generation) setState(() => _error = e.toString());
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_items.isEmpty && _loading) {
      body = const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    } else if (_items.isEmpty && _error != null) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorView(message: _error!, onRetry: refresh),
      );
    } else if (_items.isEmpty) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: widget.empty ?? const EmptyState(icon: Icons.inbox_outlined, title: 'Belum ada data'),
      );
    } else if (widget.gridDelegate != null) {
      body = SliverGrid(
        gridDelegate: widget.gridDelegate!,
        delegate: SliverChildBuilderDelegate(
          (context, i) => widget.itemBuilder(context, _items[i], refresh),
          childCount: _items.length,
        ),
      );
    } else {
      body = SliverList.separated(
        itemCount: _items.length,
        separatorBuilder: (_, _) => widget.divided ? const Divider(indent: 16) : const SizedBox(height: 12),
        itemBuilder: (context, i) => widget.itemBuilder(context, _items[i], refresh),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          // Muat halaman berikutnya saat mendekati bawah (tidak otomatis mengulang bila error)
          if (_error == null && n.metrics.pixels >= n.metrics.maxScrollExtent - 400) _loadMore();
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (widget.header != null) SliverToBoxAdapter(child: widget.header),
            if (widget.countLabel != null && _items.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: Text(widget.countLabel!(_total).toUpperCase(), style: formLabel()),
                ),
              ),
            SliverPadding(padding: widget.padding, sliver: body),
            if (_items.isNotEmpty && (_loading || _error != null || !_hasMore))
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  child: Center(
                    child: _loading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                        : _error != null
                        ? TextButton.icon(
                            onPressed: _loadMore,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Gagal memuat. Coba lagi'),
                          )
                        : (_page > 1 ? Text('— semua sudah ditampilkan —', style: formLabel(color: AppColors.faint)) : null),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
