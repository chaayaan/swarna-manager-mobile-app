import '../core/api_response.dart';

/// `{page, per_page, total, pages, has_more}`
class Pagination {
  final int page;
  final int perPage;
  final int total;
  final int pages;
  final bool hasMore;

  const Pagination({
    this.page = 1,
    this.perPage = 20,
    this.total = 0,
    this.pages = 1,
    this.hasMore = false,
  });

  factory Pagination.fromJson(dynamic json) {
    final m = J.map(json);
    final page = J.integer(m['page'], 1);
    final pages = J.integer(m['pages'], 1);
    return Pagination(
      page: page,
      perPage: J.integer(m['per_page'], 20),
      total: J.integer(m['total']),
      pages: pages,
      hasMore: m.containsKey('has_more') ? J.boolean(m['has_more']) : page < pages,
    );
  }
}

/// One page of results.
class PagedResult<T> {
  final List<T> items;
  final Pagination pagination;
  const PagedResult(this.items, this.pagination);
}
