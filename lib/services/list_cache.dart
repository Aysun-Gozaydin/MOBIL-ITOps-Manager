import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/enums.dart';

/// Telefonda saklanan metinler. Test, yerine bellektekini verir.
abstract interface class ListStorage {
  Future<Set<String>> keys();
  Future<String?> read(String key);
  Future<void> write(String key, String text);
  Future<void> delete(Set<String> keys);
}

class PrefsListStorage implements ListStorage {
  final _prefs = SharedPreferencesAsync();

  @override
  Future<Set<String>> keys() => _prefs.getKeys();

  @override
  Future<String?> read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String text) => _prefs.setString(key, text);

  @override
  Future<void> delete(Set<String> keys) => _prefs.clear(allowList: keys);
}

/// Telefondaki kopya: satırlar, sunucudaki toplam ve alındığı zaman.
typedef SavedList<T> = ({List<T> items, int total, DateTime savedAt});

/// Son görülen listelerin telefondaki kopyaları (docs/03 "Telefonda saklanan veriler", FR-63).
///
/// Kopyalar bir kullanıcıya ve rolüne aittir. Sunucu oturumu doğrulayınca [open], çıkışta ve oturum
/// bitince [close] çağrılır; ikisinin arasında olmayan hiçbir okuma ve yazma çalışmaz.
class ListCache {
  ListCache(this._storage, {this.now = DateTime.now, this.isConnected});

  /// Uygulamanın öbür tercihlerinden ayırır; yalnızca bununla başlayanlar silinir.
  static const _prefix = 'last_list_';

  /// Bir listeden en çok bu kadar satır saklanır (ilk sayfa).
  static const maxItems = 20;

  final ListStorage _storage;
  final DateTime Function() now;

  /// Sunucuya ulaşılıyor mu? Açık listeler bunu dinler.
  final ValueListenable<bool>? isConnected;

  /// Açık oturumun anahtar başı; oturum yoksa null. Her oturumda yeni bir nesnedir: önceki
  /// oturumdan kalan [ListCopy], aynı kişi yeniden girse de çalışmaz.
  _Owner? _owner;

  /// İşler sırayla yapılır: çıkıştaki silme, süren yazmadan sonra çalışır.
  Future<void> _queue = Future.value();

  /// Oturum doğrulandı. Başka kullanıcının veya eski rolün kopyaları silinir.
  void open({required int userId, required UserRole role}) {
    final prefix = '$_prefix${userId}_${role.apiValue}_';
    if (_owner?.prefix == prefix) return;
    _owner = _Owner(prefix);
    _deleteWhere((key) => !key.startsWith(prefix));
  }

  /// Çıkış yapıldı veya oturum bitti: bütün kopyalar silinir.
  Future<void> close() {
    _owner = null;
    return _deleteWhere((_) => true);
  }

  /// Açık oturumun [name] listesinin kopyası.
  ListCopy<T> copyOf<T>(
    String name, {
    required Map<String, dynamic> Function(T item) toJson,
    required T Function(Map<String, dynamic> json) fromJson,
  }) => ListCopy._(this, _owner, name, toJson, fromJson);

  Future<void> _deleteWhere(bool Function(String key) test) => _run(() async {
    final keys = await _storage.keys();
    await _storage.delete({
      for (final key in keys)
        if (key.startsWith(_prefix) && test(key)) key,
    });
  });

  /// Kopya yardımcı bilgidir: depo çalışmazsa hata gösterilmez, kopya yok sayılır.
  Future<R?> _run<R>(Future<R?> Function() work) {
    final result = _queue
        .then((_) => work())
        .then<R?>((value) => value, onError: (Object _) => null);
    _queue = result;
    return result;
  }
}

class _Owner {
  const _Owner(this.prefix);

  final String prefix;
}

/// Bir listenin kopyası. Alındığı oturum bitince okumaz ve yazmaz.
class ListCopy<T> {
  ListCopy._(
    this._cache,
    this._owner,
    this._name,
    this._toJson,
    this._fromJson,
  );

  final ListCache _cache;
  final _Owner? _owner;
  final String _name;

  /// Yalnızca saklanabilecek alanları yazar.
  final Map<String, dynamic> Function(T item) _toJson;
  final T Function(Map<String, dynamic> json) _fromJson;

  bool get _isOpen => _owner != null && identical(_owner, _cache._owner);
  String get _key => '${_owner!.prefix}$_name';

  DateTime now() => _cache.now();
  ValueListenable<bool>? get isConnected => _cache.isConnected;

  /// Saklanan liste; yoksa veya okunamıyorsa null. Okunamayan kopya silinir.
  Future<SavedList<T>?> read() async {
    final saved = await _cache._run(() async {
      if (!_isOpen) return null;
      final text = await _cache._storage.read(_key);
      if (text == null) return null;
      try {
        return _decode(text);
      } on Object {
        await _cache._storage.delete({_key});
        return null;
      }
    });
    // Okuma sürerken çıkış yapılmış olabilir.
    return _isOpen ? saved : null;
  }

  Future<void> write(SavedList<T> list) => _cache._run(() async {
    if (!_isOpen) return;
    await _cache._storage.write(_key, _encode(list));
  });

  Future<void> delete() => _cache._run(() async {
    if (_isOpen) await _cache._storage.delete({_key});
  });

  String _encode(SavedList<T> list) => jsonEncode({
    'savedAt': list.savedAt.toUtc().toIso8601String(),
    'total': list.total,
    'items': [
      for (final item in list.items.take(ListCache.maxItems)) _toJson(item),
    ],
  });

  SavedList<T> _decode(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return (
      items: [
        for (final item in json['items'] as List<dynamic>)
          _fromJson(item as Map<String, dynamic>),
      ],
      total: json['total'] as int,
      savedAt: DateTime.parse(json['savedAt'] as String),
    );
  }
}
