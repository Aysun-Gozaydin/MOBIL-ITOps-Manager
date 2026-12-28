import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../models/audit_entry.dart';
import '../repositories/audit_repository.dart';
import 'paged_list_provider.dart';

typedef AuditFilters = ({
  AuditAction? action,
  String? entityType,
  DateTime? from,
  DateTime? to,
});

/// Denetim kaydı listesinin durumu (FR-60). Bütün süzgeçler sunucuda uygulanır.
class AuditListProvider extends PagedListProvider<AuditEntry> {
  // Salt okunur günlük; haber verecek bir yazma işlemi yoktur.
  AuditListProvider(this._repo) : super(changes: Listenable.merge(const []));

  static const AuditFilters noFilters = (
    action: null,
    entityType: null,
    from: null,
    to: null,
  );

  final AuditRepository _repo;
  List<String> _entityTypes = const [];
  AuditFilters _filters = noFilters;

  /// Son geçerli süzgeç; istekler bununla gider.
  AuditFilters _applied = noFilters;

  /// Kaydı olan türler; yüklenemediyse boştur ve süzgeç gösterilmez.
  List<String> get entityTypes => _entityTypes;

  AuditFilters get filters => _filters;

  @override
  bool get isFiltered => _filters != noFilters;

  bool get hasInvalidDates {
    final (action: _, entityType: _, :from, :to) = _filters;
    return from != null && to != null && to.isBefore(from);
  }

  /// Tarih aralığı tersse istek gitmez; ekran nedenini yazar.
  void applyFilters(AuditFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    if (hasInvalidDates) return notify();
    _applied = filters;
    load();
  }

  @override
  int idOf(AuditEntry item) => item.id;

  @override
  Future<ListSlice<AuditEntry>> fetchSlice(Object? cursor) async {
    final page = await _repo.fetchPage(
      page: cursor as int? ?? 0,
      action: _applied.action,
      entityType: _applied.entityType,
      from: _applied.from,
      to: _applied.to,
    );
    return (
      items: page.content,
      total: page.totalElements,
      next: page.hasNext ? page.page + 1 : null,
    );
  }

  @override
  void onReload() {
    if (_entityTypes.isEmpty) unawaited(_loadEntityTypes());
  }

  /// Türler yalnızca süzgeç içindir; gelmezse liste yine çalışır, yenilemede tekrar denenir.
  Future<void> _loadEntityTypes() async {
    try {
      _entityTypes = await _repo.fetchEntityTypes();
      notify();
    } on AppException {
      // Süzgeç gösterilmez.
    }
  }
}
