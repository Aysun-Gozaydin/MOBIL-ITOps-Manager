import 'package:flutter/foundation.dart';

import '../models/ticket_filters.dart';

/// Ana sayfadaki talep kartından talep listesine giden istek (FR-12, iş kuralı 14).
/// Sekme açık kaldığı için adresle taşınmaz; cihazlardaki `AssetListRequest` ile aynı yöntem.
class TicketListRequest extends ChangeNotifier {
  TicketFilters _filters = const TicketFilters();

  void open(TicketFilters filters) {
    _filters = filters;
    notifyListeners();
  }

  /// İsteği verir ve siler: sonra açılan liste (örneğin başka kullanıcınınki) onu görmez.
  TicketFilters take() {
    final filters = _filters;
    _filters = const TicketFilters();
    return filters;
  }
}
