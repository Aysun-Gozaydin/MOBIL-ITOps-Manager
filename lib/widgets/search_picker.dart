import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_exception.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import '../providers/paged_list_provider.dart';
import 'app_search_bar.dart';
import 'form_widgets.dart';
import 'skeleton.dart';

/// Panelden kayıt seçme: arama çubuğu, iskelet, hata ve "Tekrar dene", boş mesaj, satırlar.
class SearchPicker<T> extends StatefulWidget {
  const SearchPicker({
    super.key,
    required this.load,
    required this.rowOf,
    required this.emptyText,
    this.searchHint,
    this.searchHelper,
    this.matches,
  });

  /// [matches] yoksa her aramada yazılan metinle, varsa bir kez boş metinle çağrılır.
  final Future<List<T>> Function(String query) load;
  final Widget Function(T item) rowOf;
  final String Function(String query) emptyText;

  /// Verilmezse arama çubuğu gösterilmez.
  final String? searchHint;
  final String? searchHelper;

  /// Aramanın telefonda yapıldığı listede satırın aranan metne uyup uymadığı.
  final bool Function(T item, String query)? matches;

  @override
  State<SearchPicker<T>> createState() => _SearchPickerState<T>();
}

class _SearchPickerState<T> extends State<SearchPicker<T>> {
  final _search = TextEditingController();
  Timer? _timer;
  List<T>? _items;
  AppException? _error;

  /// Son isteğin numarası; geç gelen eski cevap yok sayılır.
  int _requestId = 0;

  String get _query => _search.text.trim();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final items = await widget.load(widget.matches == null ? _query : '');
      if (mounted && id == _requestId) setState(() => _items = items);
    } on AppException catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    }
  }

  void _onSearch(String _) {
    if (widget.matches != null) {
      setState(() {});
      return;
    }
    _timer?.cancel();
    _timer = Timer(PagedListProvider.searchDelay, _load);
  }

  @override
  Widget build(BuildContext context) {
    final searchHint = widget.searchHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [
        if (searchHint != null)
          AppSearchBar.field(
            hint: searchHint,
            helper: widget.searchHelper,
            controller: _search,
            onChanged: _onSearch,
          ),
        ..._results(),
      ],
    );
  }

  List<Widget> _results() {
    final error = _error;
    if (error != null) {
      return [
        MessageBox(message: error.message, isError: true),
        TextButton.icon(
          onPressed: _load,
          icon: const Icon(AppIcons.refresh),
          label: const Text('Tekrar dene'),
        ),
      ];
    }
    final items = _items;
    if (items == null) {
      return const [
        AppSkeleton(
          child: Column(
            spacing: AppSizes.lg,
            children: [
              SkeletonBox(height: AppSizes.xxxl),
              SkeletonBox(height: AppSizes.xxxl),
              SkeletonBox(height: AppSizes.xxxl),
            ],
          ),
        ),
      ];
    }
    final matches = widget.matches;
    final shown = matches == null
        ? items
        : [
            for (final item in items)
              if (matches(item, _query)) item,
          ];
    if (shown.isEmpty) return [Text(widget.emptyText(_query))];
    return [for (final item in shown) widget.rowOf(item)];
  }
}
