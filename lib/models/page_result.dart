/// Sayfalı liste cevabı (backend `PageResponse`). [page] 0'dan başlar.
class PageResult<T> {
  const PageResult({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory PageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemFromJson,
  ) => PageResult(
    content: [
      for (final item in json['content'] as List<dynamic>)
        itemFromJson(item as Map<String, dynamic>),
    ],
    page: (json['page'] as num).toInt(),
    size: (json['size'] as num).toInt(),
    totalElements: (json['totalElements'] as num).toInt(),
    totalPages: (json['totalPages'] as num).toInt(),
  );

  final List<T> content;
  final int page;
  final int size;

  /// Bütün sayfalardaki toplam kayıt sayısı.
  final int totalElements;
  final int totalPages;

  bool get hasNext => page + 1 < totalPages;
}
