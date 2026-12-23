import 'package:flutter/material.dart';

import 'empty_state.dart';
import 'error_view.dart';
import 'loading_list.dart';

/// Pull-to-refresh list with infinite scroll driven by `pagination.has_more`.
class PagedListView<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final Object? error;
  final Future<void> Function() onRefresh;
  final VoidCallback? onLoadMore;
  final Widget empty;
  final Widget? header;
  final EdgeInsetsGeometry padding;
  final double spacing;

  const PagedListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onRefresh,
    required this.empty,
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = false,
    this.error,
    this.onLoadMore,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 96),
    this.spacing = 10,
  });

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final pos = _controller.position;
    if (pos.pixels >= pos.maxScrollExtent - 300 &&
        widget.hasMore &&
        !widget.loadingMore &&
        !widget.loading) {
      widget.onLoadMore?.call();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    Widget body;
    if (w.loading && w.items.isEmpty) {
      body = Column(children: [
        if (w.header != null) w.header!,
        const Expanded(child: LoadingList()),
      ]);
    } else if (w.error != null && w.items.isEmpty) {
      body = RefreshIndicator(
        onRefresh: w.onRefresh,
        child: Column(children: [
          if (w.header != null) w.header!,
          Expanded(child: ErrorView(error: w.error!, onRetry: w.onRefresh)),
        ]),
      );
    } else if (w.items.isEmpty) {
      body = RefreshIndicator(
        onRefresh: w.onRefresh,
        child: Column(children: [
          if (w.header != null) w.header!,
          Expanded(child: ScrollableEmpty(child: w.empty)),
        ]),
      );
    } else {
      final hasHeader = w.header != null;
      final count = w.items.length + (hasHeader ? 1 : 0) + 1;
      body = RefreshIndicator(
        onRefresh: w.onRefresh,
        child: ListView.builder(
          controller: _controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: w.padding,
          itemCount: count,
          itemBuilder: (context, i) {
            if (hasHeader && i == 0) return w.header!;
            final idx = i - (hasHeader ? 1 : 0);
            if (idx == w.items.length) return _footer();
            return Padding(
              padding: EdgeInsets.only(bottom: w.spacing),
              child: w.itemBuilder(context, w.items[idx], idx),
            );
          },
        ),
      );
    }
    return body;
  }

  Widget _footer() {
    if (widget.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
      );
    }
    if (widget.hasMore) {
      return Center(
        child: TextButton(onPressed: widget.onLoadMore, child: const Text('Load more')),
      );
    }
    return const SizedBox(height: 8);
  }
}
