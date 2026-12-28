import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/app_exception.dart';
import '../core/app_icons.dart';
import '../core/view_status.dart';
import 'async_view.dart';
import 'skeleton.dart';

/// Formu açmadan önce gereken kaydı okur: yükleniyor, hata ve "bulunamadı" görünümleri.
class RecordLoader<T extends Object> extends StatefulWidget {
  const RecordLoader({
    super.key,
    required this.title,
    required this.load,
    required this.notFoundMessage,
    required this.fallbackRoute,
    required this.builder,
  });

  final String title;

  /// Kayıt yoksa null döner.
  final Future<T?> Function() load;
  final String notFoundMessage;

  /// Adresle doğrudan gelindiyse "Geri dön"ün açtığı liste.
  final String fallbackRoute;
  final Widget Function(T data) builder;

  @override
  State<RecordLoader<T>> createState() => _RecordLoaderState<T>();
}

class _RecordLoaderState<T extends Object> extends State<RecordLoader<T>> {
  ViewStatus _status = ViewStatus.loading;
  T? _data;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _status = ViewStatus.loading);
    try {
      final data = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _status = data == null ? ViewStatus.empty : ViewStatus.data;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _status = ViewStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) return widget.builder(data);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _status == ViewStatus.empty
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: widget.notFoundMessage,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(widget.fallbackRoute),
                child: const Text('Geri dön'),
              ),
            )
          : AsyncView(
              status: _status,
              error: _error,
              onRetry: _load,
              loading: const SkeletonDetail(),
              builder: (_) => const SizedBox.shrink(),
            ),
    );
  }
}
