import 'package:itops_mobile/services/list_cache.dart';

/// Telefonun tercih deposu yerine geçer; içeriği [data] ile okunur.
class MemoryListStorage implements ListStorage {
  final Map<String, String> data = {};
  bool fails = false;

  void _check() {
    if (fails) throw StateError('depo çalışmıyor');
  }

  @override
  Future<Set<String>> keys() async {
    _check();
    return data.keys.toSet();
  }

  @override
  Future<String?> read(String key) async {
    _check();
    return data[key];
  }

  @override
  Future<void> write(String key, String text) async {
    _check();
    data[key] = text;
  }

  @override
  Future<void> delete(Set<String> keys) async {
    _check();
    keys.forEach(data.remove);
  }
}
