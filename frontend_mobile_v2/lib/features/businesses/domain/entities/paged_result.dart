/// One page of results — the domain's own pagination shape.
///
/// Network envelope types (`Paged`, `ApiMeta`) stay in the data layer;
/// the repository maps them into this so domain and presentation never
/// import `core/network`.
class PagedResult<T> {
  const PagedResult({
    required this.items,
    this.total,
    this.hasNext = false,
  });

  final List<T> items;

  /// Server-side total for the whole filter (`meta.total`).
  final int? total;

  /// `meta.hasNext` — true when another page exists.
  final bool hasNext;
}
