import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../models/enums.dart';
import '../../../repositories/user_repository.dart';

/// "Kullanıcılar" satırının altındaki "2 onay bekliyor" yazısı (FR-48). "Diğer" her göründüğünde ve
/// bir hesap değişince yenilenir. Bekleyen yoksa veya sayı alınamazsa yazı çıkmaz, sayfa bozulmaz.
class PendingUsersText extends StatefulWidget {
  const PendingUsersText({super.key});

  @override
  State<PendingUsersText> createState() => _PendingUsersTextState();
}

class _PendingUsersTextState extends State<PendingUsersText> {
  late final UserRepository _users = context.read<UserRepository>();
  int _count = 0;
  bool _isVisible = false;

  /// Son isteğin numarası; geç gelen eski cevap yok sayılır.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _users.changes.addListener(_load);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Başka sekme veya üstte tam sayfa varken Flutter bu sayfanın animasyonlarını durdurur.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_isVisible) _load();
    _isVisible = isVisible;
  }

  @override
  void dispose() {
    _users.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    var count = 0;
    try {
      count = (await _users.fetchAll())
          .where((user) => user.accountStatus == AccountStatus.pending)
          .length;
    } on AppException {
      // Eski sayı yanıltır; yazı kalkar.
    }
    if (mounted && id == _requestId) setState(() => _count = count);
  }

  @override
  Widget build(BuildContext context) =>
      _count == 0 ? const SizedBox.shrink() : Text('$_count onay bekliyor');
}
